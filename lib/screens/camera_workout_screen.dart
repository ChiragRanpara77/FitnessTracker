import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';
import '../widgets/pose_painter.dart';
import '../utils/image_utils.dart';

/// Selfie-mode camera screen: shows the live front camera feed with a white
/// skeleton line fitted over the user's body (via on-device ML Kit pose
/// detection) and counts reps for the chosen exercise. A rep only counts once
/// the joint angle has swung all the way from the "down" threshold to the
/// "up" threshold (or back), so a shallow/incomplete movement is not counted
/// — live feedback text tells the person what to fix. Nothing captured here
/// is saved as a photo/video or sent anywhere — only the rep/duration count
/// and date are stored locally when the session ends.
class CameraWorkoutScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;
  final String exerciseType; // pushup | squat | bicep | situp | jumpingjack | lunge | plank

  const CameraWorkoutScreen({
    super.key,
    required this.storage,
    required this.strings,
    required this.exerciseType,
  });

  @override
  State<CameraWorkoutScreen> createState() => _CameraWorkoutScreenState();
}

class _CameraWorkoutScreenState extends State<CameraWorkoutScreen> {
  CameraController? _controller;
  final PoseDetector _poseDetector = PoseDetector(options: PoseDetectorOptions());
  bool _busy = false;
  bool _permissionDenied = false;
  bool _ready = false;
  Pose? _currentPose;
  Size? _imageSize;

  int _reps = 0;
  String _phase = 'start'; // generic phase marker, meaning depends on exercise

  // Plank (and any future hold-style exercise) is timed, not rep-counted.
  bool get _isHoldExercise => widget.exerciseType == 'plank';
  int _holdSeconds = 0;
  bool _inPosition = false;
  Timer? _holdTimer;

  // Live form feedback shown on screen — tells the person whether the last
  // movement would count, and if not, what to fix.
  String _feedback = '';
  bool _feedbackGood = false;

  @override
  void initState() {
    super.initState();
    _init();
    if (_isHoldExercise) {
      _holdTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_inPosition && mounted) {
          setState(() => _holdSeconds++);
        }
      });
    }
  }

  Future<void> _init() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() => _permissionDenied = true);
      return;
    }
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    await controller.initialize();
    if (!mounted) return;
    setState(() {
      _controller = controller;
      _ready = true;
    });
    controller.startImageStream(_onFrame);
  }

  void _onFrame(CameraImage image) async {
    if (_busy || _controller == null) return;
    _busy = true;
    try {
      final input = buildInputImage(
        image,
        _controller!.description.sensorOrientation,
        true,
      );
      if (input != null) {
        final poses = await _poseDetector.processImage(input);
        if (poses.isNotEmpty) {
          final pose = poses.first;
          _countReps(pose);
          if (mounted) {
            setState(() {
              _currentPose = pose;
              _imageSize = Size(image.width.toDouble(), image.height.toDouble());
            });
          }
        } else {
          _feedback = widget.strings.t('form_get_in_position');
          _feedbackGood = false;
          _inPosition = false;
          if (mounted) setState(() => _currentPose = null);
        }
      }
    } catch (_) {
      // ignore a bad frame and keep going
    } finally {
      _busy = false;
    }
  }

  double _angle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final ab = math.atan2(a.y - b.y, a.x - b.x);
    final cb = math.atan2(c.y - b.y, c.x - b.x);
    var angle = (ab - cb).abs() * 180 / math.pi;
    if (angle > 180) angle = 360 - angle;
    return angle;
  }

  double? _bestAngle(PoseLandmarkType a, PoseLandmarkType b, PoseLandmarkType c, Pose pose,
      {PoseLandmarkType? aAlt, PoseLandmarkType? bAlt, PoseLandmarkType? cAlt}) {
    final p1 = pose.landmarks[a];
    final p2 = pose.landmarks[b];
    final p3 = pose.landmarks[c];
    if (p1 != null && p2 != null && p3 != null && p2.likelihood > 0.5) {
      return _angle(p1, p2, p3);
    }
    if (aAlt != null && bAlt != null && cAlt != null) {
      final q1 = pose.landmarks[aAlt];
      final q2 = pose.landmarks[bAlt];
      final q3 = pose.landmarks[cAlt];
      if (q1 != null && q2 != null && q3 != null && q2.likelihood > 0.5) {
        return _angle(q1, q2, q3);
      }
    }
    return null;
  }

  void _countReps(Pose pose) {
    switch (widget.exerciseType) {
      case 'pushup':
        _countAngleRep(
          pose,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.leftElbow,
          PoseLandmarkType.leftWrist,
          altA: PoseLandmarkType.rightShoulder,
          altB: PoseLandmarkType.rightElbow,
          altC: PoseLandmarkType.rightWrist,
          downThreshold: 95,
          upThreshold: 155,
        );
        break;
      case 'bicep':
        // Same elbow-angle metric as push-up, but counted while standing —
        // the exercise label the person picked decides what the rep means.
        _countAngleRep(
          pose,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.leftElbow,
          PoseLandmarkType.leftWrist,
          altA: PoseLandmarkType.rightShoulder,
          altB: PoseLandmarkType.rightElbow,
          altC: PoseLandmarkType.rightWrist,
          downThreshold: 60,
          upThreshold: 150,
        );
        break;
      case 'squat':
        _countAngleRep(
          pose,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.leftKnee,
          PoseLandmarkType.leftAnkle,
          altA: PoseLandmarkType.rightHip,
          altB: PoseLandmarkType.rightKnee,
          altC: PoseLandmarkType.rightAnkle,
          downThreshold: 100,
          upThreshold: 160,
        );
        break;
      case 'lunge':
        _countAngleRep(
          pose,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.leftKnee,
          PoseLandmarkType.leftAnkle,
          altA: PoseLandmarkType.rightHip,
          altB: PoseLandmarkType.rightKnee,
          altC: PoseLandmarkType.rightAnkle,
          downThreshold: 110,
          upThreshold: 165,
        );
        break;
      case 'situp':
        _countAngleRep(
          pose,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.leftKnee,
          altA: PoseLandmarkType.rightShoulder,
          altB: PoseLandmarkType.rightHip,
          altC: PoseLandmarkType.rightKnee,
          downThreshold: 100,
          upThreshold: 150,
        );
        break;
      case 'jumpingjack':
        _countJumpingJack(pose);
        break;
      case 'plank':
        _updatePlank(pose);
        break;
    }
  }

  /// Counts a rep only when the angle has fully crossed from the "down"
  /// threshold to the "up" threshold (or back) — a half-hearted, shallow
  /// movement that never crosses the threshold is never counted.
  void _countAngleRep(
    Pose pose,
    PoseLandmarkType a,
    PoseLandmarkType b,
    PoseLandmarkType c, {
    required PoseLandmarkType altA,
    required PoseLandmarkType altB,
    required PoseLandmarkType altC,
    required double downThreshold,
    required double upThreshold,
  }) {
    final angle = _bestAngle(a, b, c, pose, aAlt: altA, bAlt: altB, cAlt: altC);
    if (angle == null) {
      _feedback = widget.strings.t('form_get_in_position');
      _feedbackGood = false;
      return;
    }

    if (_phase != 'down' && angle < downThreshold) {
      _phase = 'down';
    } else if (_phase == 'down' && angle > upThreshold) {
      _phase = 'up';
      setState(() => _reps++);
      _feedback = widget.strings.t('form_good');
      _feedbackGood = true;
      return;
    }

    if (_phase == 'down') {
      _feedback = widget.strings.t('form_extend_fully');
    } else {
      _feedback = widget.strings.t('form_go_lower');
    }
    _feedbackGood = false;
  }

  void _countJumpingJack(Pose pose) {
    final lw = pose.landmarks[PoseLandmarkType.leftWrist];
    final rw = pose.landmarks[PoseLandmarkType.rightWrist];
    final ls = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rs = pose.landmarks[PoseLandmarkType.rightShoulder];
    final la = pose.landmarks[PoseLandmarkType.leftAnkle];
    final ra = pose.landmarks[PoseLandmarkType.rightAnkle];
    final lh = pose.landmarks[PoseLandmarkType.leftHip];
    final rh = pose.landmarks[PoseLandmarkType.rightHip];
    if (lw == null ||
        rw == null ||
        ls == null ||
        rs == null ||
        la == null ||
        ra == null ||
        lh == null ||
        rh == null) {
      _feedback = widget.strings.t('form_get_in_position');
      _feedbackGood = false;
      return;
    }

    final shoulderWidth = (ls.x - rs.x).abs();
    final hipWidth = (lh.x - rh.x).abs();
    if (shoulderWidth < 1) return;

    final armsUp = lw.y < ls.y && rw.y < rs.y;
    final anklesSpread = (la.x - ra.x).abs() > hipWidth * 1.6;

    final open = armsUp && anklesSpread;

    if (_phase != 'open' && open) {
      _phase = 'open';
    } else if (_phase == 'open' && !open) {
      _phase = 'closed';
      setState(() => _reps++);
      _feedback = widget.strings.t('form_good');
      _feedbackGood = true;
      return;
    }
    _feedback = widget.strings.t('form_need_full_motion');
    _feedbackGood = false;
  }

  /// Plank is a hold, not a rep — "in position" means the shoulder-hip-ankle
  /// line is roughly straight. The 1-second timer only advances while this
  /// is true, so slouching or dropping out of plank pauses the clock.
  void _updatePlank(Pose pose) {
    final angle = _bestAngle(
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.leftAnkle,
      pose,
      aAlt: PoseLandmarkType.rightShoulder,
      bAlt: PoseLandmarkType.rightHip,
      cAlt: PoseLandmarkType.rightAnkle,
    );
    if (angle == null || angle < 150) {
      _inPosition = false;
      _feedback = widget.strings.t('form_get_in_position');
      _feedbackGood = false;
      return;
    }
    _inPosition = true;
    _feedback = widget.strings.t('form_hold_steady');
    _feedbackGood = true;
  }

  Future<void> _finish() async {
    final session = <String, dynamic>{
      'type': widget.exerciseType,
      'date': DateTime.now().toString().substring(0, 16),
    };
    if (_isHoldExercise) {
      session['duration'] = _holdSeconds;
    } else {
      session['reps'] = _reps;
    }
    await widget.storage.addSession(session);
    if (mounted) Navigator.pop(context);
  }

  String _exerciseLabel(AppStrings s) {
    switch (widget.exerciseType) {
      case 'squat':
        return s.t('exercise_squat_name');
      case 'lunge':
        return s.t('exercise_lunge_name');
      case 'bicep':
        return s.t('exercise_bicep_name');
      case 'situp':
        return s.t('exercise_situp_name');
      case 'jumpingjack':
        return s.t('exercise_jumpingjack_name');
      case 'plank':
        return s.t('exercise_plank_name');
      default:
        return s.t('exercise_pushup_name');
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller?.stopImageStream();
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final title = _exerciseLabel(s);
    if (_permissionDenied) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(s.t('permission_needed'), textAlign: TextAlign.center),
          ),
        ),
      );
    }
    if (!_ready || _controller == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: [
        TextButton(
          onPressed: _finish,
          child: Text(s.t('finish_workout'), style: const TextStyle(color: Colors.white)),
        ),
      ]),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_controller!),
          if (_currentPose != null && _imageSize != null)
            CustomPaint(
              painter: PosePainter(pose: _currentPose!, imageSize: _imageSize!, isFrontCamera: true),
            ),
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _currentPose != null ? s.t('pose_ok') : s.t('pose_missing'),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                if (_feedback.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: (_feedbackGood ? Colors.green : Colors.orange).withOpacity(0.88),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _feedback,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(_isHoldExercise ? s.t('plank_hold') : s.t('reps'),
                        style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    Text(
                      _isHoldExercise ? '$_holdSeconds${s.t('seconds_short')}' : '$_reps',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
