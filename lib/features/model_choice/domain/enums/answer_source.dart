/// Where Khadeja's answers come from.
enum AnswerSource {
  /// Gemma, downloaded once and run on the phone.
  onDevice,

  /// Gemini, through Firebase AI Logic.
  cloud;

  static AnswerSource? parse(String? name) => values.asNameMap()[name];
}
