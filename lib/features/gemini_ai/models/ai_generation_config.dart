/// Generation parameters passed to an [AiClient] call.
class AiGenerationConfig {
  const AiGenerationConfig({
    this.model,
    this.systemInstruction,
    this.temperature,
    this.maxOutputTokens,
  });

  final String? model;
  final String? systemInstruction;
  final double? temperature;
  final int? maxOutputTokens;
}
