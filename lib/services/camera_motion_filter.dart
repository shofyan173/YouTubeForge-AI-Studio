/// Builds FFmpeg zoompan filters for Motion Studio camera presets.
class CameraMotionFilter {
  static String? build({
    required String motion,
    required double intensity,
    required int width,
    required int height,
    required int frameRate,
    required int durationMs,
  }) {
    final amount = intensity.clamp(0.0, 1.0);
    if (motion == 'Diam' || amount == 0 || durationMs <= 0) return null;
    if (width <= 0 || height <= 0 || frameRate <= 0) {
      throw ArgumentError('Ukuran output dan frame rate harus positif.');
    }

    final frames = (durationMs * frameRate / 1000).ceil().clamp(1, 2147483647);
    final i = amount.toStringAsFixed(3);
    final maxZoom = (1 + 0.16 * amount).toStringAsFixed(4);
    final progress = 'min(on/$frames,1)';
    String zoom = '1+0.10*$i';
    String x = '(iw-iw/zoom)/2';
    String y = '(ih-ih/zoom)/2';

    switch (motion) {
      case 'Zoom in':
      case 'Dolly in':
        zoom = '1+0.16*$i*$progress';
        break;
      case 'Zoom out':
      case 'Dolly out':
        zoom = '$maxZoom-0.16*$i*$progress';
        break;
      case 'Pan kiri':
      case 'Tracking':
        zoom = '1+0.12*$i';
        x = '(iw-iw/zoom)*$progress';
        break;
      case 'Pan kanan':
        zoom = '1+0.12*$i';
        x = '(iw-iw/zoom)*(1-$progress)';
        break;
      case 'Tilt atas':
        zoom = '1+0.12*$i';
        y = '(ih-ih/zoom)*$progress';
        break;
      case 'Tilt bawah':
        zoom = '1+0.12*$i';
        y = '(ih-ih/zoom)*(1-$progress)';
        break;
      case 'Orbit':
        zoom = '1+0.14*$i';
        x = '(iw-iw/zoom)*(0.5+0.5*sin(2*PI*$progress))';
        y = '(ih-ih/zoom)*(0.5-0.5*cos(2*PI*$progress))';
        break;
      case 'Handheld halus':
        zoom = '1+0.10*$i';
        x = '(iw-iw/zoom)*(0.5+0.08*sin(2*PI*2*$progress))';
        y = '(ih-ih/zoom)*(0.5+0.08*cos(2*PI*2*$progress))';
        break;
      default:
        return null;
    }

    return "zoompan=z='$zoom':x='$x':y='$y':d=1:s=${width}x$height:fps=$frameRate";
  }
}
