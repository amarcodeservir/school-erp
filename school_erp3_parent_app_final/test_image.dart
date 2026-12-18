import 'package:image/image.dart' as img;
void main() {
  final img1 = img.Image(width: 112, height: 112);
  final pixel = img1.getPixel(0, 0);
  print('R: ${pixel.r}');
  print('G: ${pixel.g}');
  print('B: ${pixel.b}');
  print('Done');
}
