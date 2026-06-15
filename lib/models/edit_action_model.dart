class EditAction {
  final String type; // rotate, gray, bw
  final dynamic value;

  EditAction(this.type, this.value);

  Map<String, dynamic> toJson() => {
        "type": type,
        "value": value,
      };
}
