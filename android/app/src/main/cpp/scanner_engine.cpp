#include <opencv2/opencv.hpp>
#include <jni.h>
#include <string>
#include <vector>
#include <cmath>
#include <algorithm>
#include <nlohmann/json.hpp>

using namespace cv;
using namespace std;
using json = nlohmann::json;


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                         UTILITY HELPERS                                 ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string saveImage(const Mat& img, const string& input, const string& suffix) {
    string out = input + suffix + ".jpg";
    imwrite(out, img);
    return out;
}

// Order corners: top-left, top-right, bottom-right, bottom-left
vector<Point2f> orderCorners(vector<Point2f> pts) {
    // Sort by y (top two vs bottom two)
    sort(pts.begin(), pts.end(), [](const Point2f& a, const Point2f& b) {
        return a.y < b.y;
    });

    // Top two: sort by x
    vector<Point2f> top = { pts[0], pts[1] };
    sort(top.begin(), top.end(), [](const Point2f& a, const Point2f& b) {
        return a.x < b.x;
    });

    // Bottom two: sort by x
    vector<Point2f> bot = { pts[2], pts[3] };
    sort(bot.begin(), bot.end(), [](const Point2f& a, const Point2f& b) {
        return a.x < b.x;
    });

    // TL, TR, BR, BL
    return { top[0], top[1], bot[1], bot[0] };
}

double distanceBetween(Point2f a, Point2f b) {
    return sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2));
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                      EXISTING OPERATIONS                                ║
// ╚══════════════════════════════════════════════════════════════════════════╝

Mat rotateImg(Mat img, int deg) {
    Mat out;
    if      (deg == 90)  rotate(img, out, ROTATE_90_CLOCKWISE);
    else if (deg == 180) rotate(img, out, ROTATE_180);
    else if (deg == 270) rotate(img, out, ROTATE_90_COUNTERCLOCKWISE);
    else                 out = img;
    return out;
}

Mat grayImg(Mat img) {
    if (img.channels() == 1) return img;
    Mat out;
    cvtColor(img, out, COLOR_BGR2GRAY);
    return out;
}

Mat bwImg(Mat img) {
    Mat gray;
    if (img.channels() == 1) gray = img;
    else cvtColor(img, gray, COLOR_BGR2GRAY);
    Mat bw;
    adaptiveThreshold(gray, bw, 255, ADAPTIVE_THRESH_GAUSSIAN_C, THRESH_BINARY, 31, 15);
    return bw;
}

Mat brightnessImg(Mat img, int beta) {
    Mat out;
    img.convertTo(out, -1, 1, beta);
    return out;
}

Mat contrastImg(Mat img, double alpha) {
    Mat out;
    img.convertTo(out, -1, alpha, 0);
    return out;
}

Mat sharpenImg(Mat img) {
    Mat out;
    Mat kernel = (Mat_<float>(3,3) <<
                                   0, -1,  0,
            -1,  5, -1,
            0, -1,  0);
    filter2D(img, out, img.depth(), kernel);
    return out;
}

Mat denoiseImg(Mat img) {
    Mat out;
    if (img.channels() == 1)
        fastNlMeansDenoising(img, out, 10, 7, 21);
    else
        fastNlMeansDenoisingColored(img, out, 10, 10, 7, 21);
    return out;
}

Mat autoContrastImg(Mat img) {
    Mat gray;
    if (img.channels() == 1) gray = img;
    else cvtColor(img, gray, COLOR_BGR2GRAY);
    Ptr<CLAHE> clahe = createCLAHE(2.0, Size(8, 8));
    Mat out;
    clahe->apply(gray, out);
    return out;
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                    NEW: DOCUMENT EDGE DETECTION                         ║
// ║  Returns JSON: { found: bool, corners: [{x,y},{x,y},{x,y},{x,y}],      ║
// ║                  imageWidth: int, imageHeight: int }                    ║
// ║  Corners order: top-left, top-right, bottom-right, bottom-left          ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string detectDocumentEdges(const string& imagePath) {

    Mat img = imread(imagePath);
    if (img.empty()) {
        return R"({"found":false,"corners":[],"imageWidth":0,"imageHeight":0})";
    }

    int origW = img.cols;
    int origH = img.rows;

    // ── 1. Downscale for fast processing ────────────────────────────────────
    double scale = 800.0 / max(origW, origH);
    Mat small;
    resize(img, small, Size(), scale, scale);

    // ── 2. Pre-process ───────────────────────────────────────────────────────
    Mat gray;
    cvtColor(small, gray, COLOR_BGR2GRAY);

    // Bilateral filter: preserves edges while removing noise
    Mat filtered;
    bilateralFilter(gray, filtered, 9, 75, 75);

    // Canny edge detection with auto thresholds via Otsu
    Mat blurred;
    if (blurred.empty() || blurred.cols <= 0 || blurred.rows <= 0) {
        return R"({"found":false,"corners":[],"imageWidth":0,"imageHeight":0})";
    }
    GaussianBlur(filtered, blurred, Size(5, 5), 0);
    Mat otsuOut;
    double otsuThresh = threshold(
            blurred,
            otsuOut,
            0,
            255,
            THRESH_BINARY | THRESH_OTSU
    );
    Mat edges;
    Canny(blurred, edges, otsuThresh * 0.5, otsuThresh);

    // Dilate edges to close gaps
    Mat dilated;
    Mat kernel = getStructuringElement(MORPH_RECT, Size(3, 3));
    dilate(edges, dilated, kernel, Point(-1,-1), 2);

    // ── 3. Find contours ─────────────────────────────────────────────────────
    vector<vector<Point>> contours;
    findContours(dilated, contours, RETR_LIST, CHAIN_APPROX_SIMPLE);

    // Sort contours by area descending
    sort(contours.begin(), contours.end(), [](const vector<Point>& a, const vector<Point>& b) {
        return contourArea(a) > contourArea(b);
    });

    double imgArea = small.cols * small.rows;
    vector<Point2f> docCorners;
    bool found = false;

    // ── 4. Find largest 4-sided contour ──────────────────────────────────────
    for (auto& cnt : contours) {

        double area = contourArea(cnt);

        // Skip tiny contours (< 15% of image area)
        if (area < imgArea * 0.15) continue;

        double peri = arcLength(cnt, true);
        vector<Point> approx;
        approxPolyDP(cnt, approx, 0.02 * peri, true);

        if (approx.size() == 4 && isContourConvex(approx)) {
            docCorners.clear();
            for (auto& p : approx) {
                docCorners.push_back(Point2f(p.x / scale, p.y / scale));
            }
            found = true;
            break;
        }
    }

    // ── 5. Fallback: if no quad found, use full image corners ─────────────
    if (!found) {
        float margin = 0.05f;
        docCorners = {
                { origW * margin,          origH * margin },
                { origW * (1.0f - margin), origH * margin },
                { origW * (1.0f - margin), origH * (1.0f - margin) },
                { origW * margin,          origH * (1.0f - margin) }
        };
    }

    // ── 6. Order corners consistently: TL, TR, BR, BL ────────────────────
    vector<Point2f> ordered = orderCorners(docCorners);

    // ── 7. Build JSON response ────────────────────────────────────────────
    json result;
    result["found"]       = found;
    result["imageWidth"]  = origW;
    result["imageHeight"] = origH;
    result["corners"]     = json::array();

    for (auto& pt : ordered) {
        result["corners"].push_back({ {"x", (int)pt.x}, {"y", (int)pt.y} });
    }

    return result.dump();
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                  NEW: PERSPECTIVE WARP (CROP)                           ║
// ║  Takes image path + 4 corners JSON → returns warped image path          ║
// ║  cornersJson: [{"x":..,"y":..}, {"x":..,"y":..}, ...]                  ║
// ║  Order expected: top-left, top-right, bottom-right, bottom-left         ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string perspectiveWarp(const string& imagePath, const string& cornersJson) {

    Mat img = imread(imagePath);
    if (img.empty()) return "";

    json corners = json::parse(cornersJson);
    if (corners.size() != 4) return "";

    vector<Point2f> src;
    for (auto& c : corners) {
        src.push_back(Point2f(c["x"].get<float>(), c["y"].get<float>()));
    }

    // Re-order to ensure TL, TR, BR, BL
    src = orderCorners(src);

    Point2f tl = src[0], tr = src[1], br = src[2], bl = src[3];

    // Compute output dimensions
    double widthTop    = distanceBetween(tl, tr);
    double widthBottom = distanceBetween(bl, br);
    double maxWidth    = max(widthTop, widthBottom);

    double heightLeft  = distanceBetween(tl, bl);
    double heightRight = distanceBetween(tr, br);
    double maxHeight   = max(heightLeft, heightRight);

    vector<Point2f> dst = {
            { 0,                   0            },
            { (float)maxWidth - 1, 0            },
            { (float)maxWidth - 1, (float)maxHeight - 1 },
            { 0,                   (float)maxHeight - 1 }
    };

    Mat M = getPerspectiveTransform(src, dst);
    Mat warped;
    warpPerspective(img, warped, M, Size((int)maxWidth, (int)maxHeight));

    return saveImage(warped, imagePath, "_warped");
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║               NEW: SHADOW / BACKGROUND REMOVAL                          ║
// ║  Removes uneven lighting and shadows from scanned documents             ║
// ╚══════════════════════════════════════════════════════════════════════════╝

Mat removeShadowMat(Mat img) {

    // Split into channels
    vector<Mat> channels;
    split(img, channels);

    vector<Mat> result_channels;

    for (auto& ch : channels) {
        // Dilate to get background estimate
        Mat dilated;
        Mat kernel = getStructuringElement(MORPH_RECT, Size(7, 7));
        dilate(ch, dilated, kernel);

        // Blur the background estimate
        Mat bg;
        GaussianBlur(dilated, bg, Size(21, 21), 0);

        // Subtract foreground from background to normalize
        Mat diff;
        absdiff(ch, bg, diff);

        // Invert and normalize
        Mat inv;
        bitwise_not(diff, inv);

        Mat normalized;
        normalize(inv, normalized, 0, 255, NORM_MINMAX);

        result_channels.push_back(normalized);
    }

    Mat out;
    merge(result_channels, out);
    return out;
}

string removeShadow(const string& imagePath) {
    Mat img = imread(imagePath);
    if (img.empty()) return "";
    Mat out = removeShadowMat(img);
    return saveImage(out, imagePath, "_noshadow");
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║               NEW: MAGIC COLOR (CamScanner "Magic" mode)                ║
// ║  Enhances document: removes background, boosts text contrast,           ║
// ║  cleans up colors — closest to CamScanner's Magic filter                ║
// ╚══════════════════════════════════════════════════════════════════════════╝

Mat magicColorMat(Mat img) {

    // ── Step 1: Remove shadows / normalize background ─────────────────────
    Mat noShadow = removeShadowMat(img);

    // ── Step 2: CLAHE per channel for local contrast enhancement ──────────
    vector<Mat> channels;
    split(noShadow, channels);

    Ptr<CLAHE> clahe = createCLAHE(3.0, Size(8, 8));
    vector<Mat> enhanced;

    for (auto& ch : channels) {
        Mat out;
        clahe->apply(ch, out);
        enhanced.push_back(out);
    }

    Mat merged;
    merge(enhanced, merged);

    // ── Step 3: Slight sharpening ─────────────────────────────────────────
    Mat sharpened = sharpenImg(merged);

    // ── Step 4: Boost saturation for color documents ──────────────────────
    Mat hsv;
    cvtColor(sharpened, hsv, COLOR_BGR2HSV);

    vector<Mat> hsvCh;
    split(hsv, hsvCh);

    // Boost saturation by ~30%
    hsvCh[1].convertTo(hsvCh[1], -1, 1.3, 0);

    // Slightly boost value (brightness)
    hsvCh[2].convertTo(hsvCh[2], -1, 1.05, 10);

    Mat hsvBoosted;
    merge(hsvCh, hsvBoosted);

    Mat out;
    cvtColor(hsvBoosted, out, COLOR_HSV2BGR);

    return out;
}

string magicColor(const string& imagePath) {
    Mat img = imread(imagePath);
    if (img.empty()) return "";
    Mat out = magicColorMat(img);
    return saveImage(out, imagePath, "_magic");
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║           NEW: GENERATE THUMBNAIL PREVIEWS FOR FILTER CAROUSEL          ║
// ║  Flutter calls this once → gets paths for all filter previews           ║
// ║  Returns JSON: { original, magic, gray, bw, sharpen, autoContrast }     ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string generateFilterPreviews(const string& imagePath) {

    Mat img = imread(imagePath);
    if (img.empty()) return "{}";

    // Downscale to thumbnail (max 300px side) for speed
    double scale = 300.0 / max(img.cols, img.rows);
    Mat thumb;
    resize(img, thumb, Size(), scale, scale);

    auto savePrev = [&](const Mat& m, const string& suffix) -> string {
        string path = imagePath + suffix + "_prev.jpg";
        imwrite(path, m);
        return path;
    };

    json result;

    // Original
    result["original"] = savePrev(thumb, "_orig");

    // Magic Color
    result["magic"] = savePrev(magicColorMat(thumb), "_magic");

    // Grayscale
    result["gray"] = savePrev(grayImg(thumb), "_gray");

    // Black & White
    result["bw"] = savePrev(bwImg(thumb), "_bw");

    // Sharpen
    result["sharpen"] = savePrev(sharpenImg(thumb), "_sharpen");

    // Auto Contrast
    {
        // autoContrastImg returns grayscale; convert back for consistent previews
        Mat ac = autoContrastImg(thumb);
        Mat acColor;
        if (ac.channels() == 1) cvtColor(ac, acColor, COLOR_GRAY2BGR);
        else acColor = ac;
        result["autoContrast"] = savePrev(acColor, "_autocontrast");
    }

    // No Shadow
    result["noShadow"] = savePrev(removeShadowMat(thumb), "_noshadow");

    return result.dump();
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                    NEW: APPLY SINGLE FILTER                             ║
// ║  Flutter calls this when user taps a filter in the carousel             ║
// ║  filterName: "magic" | "gray" | "bw" | "sharpen" |                     ║
// ║              "autoContrast" | "noShadow" | "original"                   ║
// ║  Returns: saved image path                                              ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string applyFilter(const string& imagePath, const string& filterName) {

    Mat img = imread(imagePath);
    if (img.empty()) return "";

    Mat out;

    if      (filterName == "magic")        out = magicColorMat(img);
    else if (filterName == "gray")         out = grayImg(img);
    else if (filterName == "bw")           out = bwImg(img);
    else if (filterName == "sharpen")      out = sharpenImg(img);
    else if (filterName == "autoContrast") {
        Mat ac = autoContrastImg(img);
        if (ac.channels() == 1) cvtColor(ac, out, COLOR_GRAY2BGR);
        else out = ac;
    }
    else if (filterName == "noShadow")     out = removeShadowMat(img);
    else                                   out = img; // "original"

    return saveImage(out, imagePath, "_" + filterName);
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                      EXISTING: RENDER STACK                             ║
// ╚══════════════════════════════════════════════════════════════════════════╝

string renderStack(const string& path, const string& stackJson) {

    Mat img = imread(path);
    if (img.empty()) return "";

    json ops = json::parse(stackJson);

    for (auto& op : ops) {
        string type = op["type"];

        if      (type == "rotate")       img = rotateImg(img, op["params"]["angle"].get<int>());
        else if (type == "gray")         img = grayImg(img);
        else if (type == "bw")           img = bwImg(img);
        else if (type == "brightness")   img = brightnessImg(img, op["params"]["beta"].get<int>());
        else if (type == "contrast")     img = contrastImg(img, op["params"]["alpha"].get<double>());
        else if (type == "sharpen")      img = sharpenImg(img);
        else if (type == "denoise")      img = denoiseImg(img);
        else if (type == "autoContrast") img = autoContrastImg(img);
        else if (type == "magic")        img = magicColorMat(img);
        else if (type == "noShadow")     img = removeShadowMat(img);
        else if (type == "warp") {
            // inline warp inside a stack: cornersJson in params
            string cj = op["params"]["corners"].dump();
            string warped = perspectiveWarp(path, cj);
            if (!warped.empty()) img = imread(warped);
        }
    }

    return saveImage(img, path, "_stack");
}


// ╔══════════════════════════════════════════════════════════════════════════╗
// ║                         JNI BINDINGS                                    ║
// ║  All methods live on MainActivity for platform channel usage            ║
// ╚══════════════════════════════════════════════════════════════════════════╝

extern "C" {

// ── renderStack (existing) ───────────────────────────────────────────────────
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_renderStack(
        JNIEnv* env, jobject,
        jstring input_, jstring stack_)
{
    const char* input = env->GetStringUTFChars(input_, nullptr);
    const char* stack = env->GetStringUTFChars(stack_, nullptr);
    string result = renderStack(input, stack);
    env->ReleaseStringUTFChars(input_, input);
    env->ReleaseStringUTFChars(stack_, stack);
    return env->NewStringUTF(result.c_str());
}

// ── detectEdges ──────────────────────────────────────────────────────────────
// Flutter sends: imagePath (String)
// Returns JSON string:
//   { found: bool, corners: [{x,y}x4], imageWidth: int, imageHeight: int }
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_detectEdges(
        JNIEnv* env, jobject,
        jstring imagePath_)
{
    const char* imagePath = env->GetStringUTFChars(imagePath_, nullptr);
    string result = detectDocumentEdges(imagePath);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    return env->NewStringUTF(result.c_str());
}

// ── perspectiveWarp ──────────────────────────────────────────────────────────
// Flutter sends: imagePath (String), cornersJson (String)
//   cornersJson = JSON array of 4 {x, y} objects (TL, TR, BR, BL)
// Returns: output image path (String)
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_perspectiveWarp(
        JNIEnv* env, jobject,
        jstring imagePath_, jstring cornersJson_)
{
    const char* imagePath   = env->GetStringUTFChars(imagePath_, nullptr);
    const char* cornersJson = env->GetStringUTFChars(cornersJson_, nullptr);
    string result = perspectiveWarp(imagePath, cornersJson);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    env->ReleaseStringUTFChars(cornersJson_, cornersJson);
    return env->NewStringUTF(result.c_str());
}

// ── removeShadow ─────────────────────────────────────────────────────────────
// Flutter sends: imagePath (String)
// Returns: output image path (String)
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_removeShadow(
        JNIEnv* env, jobject,
        jstring imagePath_)
{
    const char* imagePath = env->GetStringUTFChars(imagePath_, nullptr);
    string result = removeShadow(imagePath);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    return env->NewStringUTF(result.c_str());
}

// ── magicColor ───────────────────────────────────────────────────────────────
// Flutter sends: imagePath (String)
// Returns: output image path (String)
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_magicColor(
        JNIEnv* env, jobject,
        jstring imagePath_)
{
    const char* imagePath = env->GetStringUTFChars(imagePath_, nullptr);
    string result = magicColor(imagePath);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    return env->NewStringUTF(result.c_str());
}

// ── generateFilterPreviews ───────────────────────────────────────────────────
// Flutter sends: imagePath (String) — should be AFTER warp/crop
// Returns JSON:
//   { original, magic, gray, bw, sharpen, autoContrast, noShadow }
//   Each value is the saved thumbnail path Flutter can load with Image.file()
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_generateFilterPreviews(
        JNIEnv* env, jobject,
        jstring imagePath_)
{
    const char* imagePath = env->GetStringUTFChars(imagePath_, nullptr);
    string result = generateFilterPreviews(imagePath);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    return env->NewStringUTF(result.c_str());
}

// ── applyFilter ──────────────────────────────────────────────────────────────
// Flutter sends: imagePath (String), filterName (String)
//   filterName: "magic" | "gray" | "bw" | "sharpen" |
//               "autoContrast" | "noShadow" | "original"
// Returns: output image path (String)
JNIEXPORT jstring JNICALL
Java_com_filcon_app_MainActivity_applyFilter(
        JNIEnv* env, jobject,
        jstring imagePath_, jstring filterName_)
{
    const char* imagePath  = env->GetStringUTFChars(imagePath_, nullptr);
    const char* filterName = env->GetStringUTFChars(filterName_, nullptr);
    string result = applyFilter(imagePath, filterName);
    env->ReleaseStringUTFChars(imagePath_, imagePath);
    env->ReleaseStringUTFChars(filterName_, filterName);
    return env->NewStringUTF(result.c_str());
}

} // extern "C"
