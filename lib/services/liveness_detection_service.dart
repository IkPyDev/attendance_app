import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum LivenessChallenge {
  blink,
  smile,
  turnLeft,
  turnRight,
  lookUp,
}

class LivenessDetectionService {
  // Bir sessiyada 3 ta tasodifiy challenge tanlanadi
  static const int challengeCount = 3;

  // Threshold qiymatlari
  static const double _blinkOpenThreshold = 0.6;
  static const double _blinkClosedThreshold = 0.25;
  static const double _smileThreshold = 0.35;
  static const double _headTurnAngle = 18.0; // gradus
  static const double _headUpAngle = 12.0; // gradus

  final List<LivenessChallenge> _selected = [];
  int _currentIndex = 0;

  // Holat — ko'z qisish (open -> closed -> open)
  bool _eyesWereOpen = true;
  bool _eyesWereClosed = false;

  // Holat — tabassum (no smile -> smile)
  bool _wasSmiling = false;

  LivenessDetectionService() {
    _pickChallenges();
  }

  void _pickChallenges() {
    final pool = LivenessChallenge.values.toList();
    pool.shuffle(math.Random());
    _selected
      ..clear()
      ..addAll(pool.take(challengeCount));
  }

  void reset() {
    _currentIndex = 0;
    _eyesWereOpen = true;
    _eyesWereClosed = false;
    _wasSmiling = false;
    _pickChallenges();
  }

  bool get isCompleted => _currentIndex >= _selected.length;

  double get progress =>
      _selected.isEmpty ? 0 : _currentIndex / _selected.length;

  LivenessChallenge? get current =>
      isCompleted ? null : _selected[_currentIndex];

  String get currentInstruction {
    if (isCompleted) return 'Tayyor! ✓';
    return _instructionFor(_selected[_currentIndex]);
  }

  String _instructionFor(LivenessChallenge c) {
    switch (c) {
      case LivenessChallenge.blink:
        return 'Ko\'zingizni qisib oching';
      case LivenessChallenge.smile:
        return 'Jilmayib qo\'ying';
      case LivenessChallenge.turnLeft:
        return 'Boshingizni chapga buring';
      case LivenessChallenge.turnRight:
        return 'Boshingizni o\'ngga buring';
      case LivenessChallenge.lookUp:
        return 'Yuqoriga qarang';
    }
  }

  // Har bir frame uchun chaqiriladi. Bajarilgan challenge'ni indeksni oshiradi.
  // Qaytishi: hozirgi challenge tugagan-tugamaganligi haqida info.
  Map<String, dynamic> update(Face face) {
    if (isCompleted) {
      return {
        'completed': true,
        'instruction': 'Tayyor! ✓',
        'progress': 1.0,
      };
    }

    final c = _selected[_currentIndex];
    final ok = _check(c, face);
    if (ok) _currentIndex++;

    return {
      'completed': isCompleted,
      'instruction': currentInstruction,
      'progress': progress,
      'challengeIndex': _currentIndex,
      'totalChallenges': _selected.length,
    };
  }

  bool _check(LivenessChallenge c, Face face) {
    switch (c) {
      case LivenessChallenge.blink:
        return _checkBlink(face);
      case LivenessChallenge.smile:
        return _checkSmile(face);
      case LivenessChallenge.turnLeft:
        // ML Kit: headEulerAngleY > 0 = chapga, < 0 = o'ngga (qurilmaga qaragandagi mantiq)
        // Lekin foydalanuvchi nuqtai nazarida: bosh chapga = angleY positive
        return (face.headEulerAngleY ?? 0) > _headTurnAngle;
      case LivenessChallenge.turnRight:
        return (face.headEulerAngleY ?? 0) < -_headTurnAngle;
      case LivenessChallenge.lookUp:
        // headEulerAngleX > 0 = yuqoriga qaragan (ML Kit konvensiyasi)
        return (face.headEulerAngleX ?? 0) > _headUpAngle;
    }
  }

  bool _checkBlink(Face face) {
    final left = face.leftEyeOpenProbability ?? 1.0;
    final right = face.rightEyeOpenProbability ?? 1.0;
    final avg = (left + right) / 2;

    if (_eyesWereOpen && avg < _blinkClosedThreshold) {
      _eyesWereOpen = false;
      _eyesWereClosed = true;
      return false;
    }
    if (_eyesWereClosed && avg > _blinkOpenThreshold) {
      _eyesWereOpen = true;
      _eyesWereClosed = false;
      return true; // bir tsikl bajarildi
    }
    return false;
  }

  bool _checkSmile(Face face) {
    final s = face.smilingProbability;
    debugPrint('[Liveness] smilingProbability = $s');
    if (s == null) return false;
    if (!_wasSmiling && s > _smileThreshold) {
      _wasSmiling = true;
      return true;
    }
    return false;
  }
}
