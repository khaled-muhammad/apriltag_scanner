/// Represents a single AprilTag marker detection from the camera.
///
/// Used for classroom response cards where:
/// - [id] = student ID (tag ID)
/// - [answer] = selected answer (A/B/C/D) derived from card rotation
class MarkerDetection {
  /// The AprilTag marker ID (e.g., student ID).
  final int id;

  /// The answer derived from card rotation: A, B, C, or D.
  final String answer;

  /// Rotation in degrees (0-360).
  final double rotation;

  /// Detection confidence (0.0 to 1.0).
  final double confidence;

  /// Normalized x coordinate (0.0 to 1.0) of marker center.
  final double x;

  /// Normalized y coordinate (0.0 to 1.0) of marker center.
  final double y;

  const MarkerDetection({
    required this.id,
    required this.answer,
    required this.rotation,
    required this.confidence,
    required this.x,
    required this.y,
  });

  factory MarkerDetection.fromJson(Map<dynamic, dynamic> json) {
    return MarkerDetection(
      id: (json['id'] as num).toInt(),
      answer: json['answer'] as String,
      rotation: (json['rotation'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'answer': answer,
        'rotation': rotation,
        'confidence': confidence,
        'x': x,
        'y': y,
      };

  @override
  String toString() =>
      'MarkerDetection(id: $id, answer: $answer, rotation: $rotation, confidence: $confidence, x: $x, y: $y)';
}
