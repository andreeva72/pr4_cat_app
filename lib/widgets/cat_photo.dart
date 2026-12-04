import 'package:flutter/material.dart';

class CatPhoto extends StatelessWidget {
  const CatPhoto({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    const photos = {
      'siberian': 'assets/cats/siberian.jpg',
      'british shorthair': 'assets/cats/british_shorthair.jpg',
      'abyssinian': 'assets/cats/abyssinian.jpg',
    };
    final path = photos[name.toLowerCase()];
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 64,
        height: 64,
        child: path == null
            ? const Tooltip(
                message: 'Фото пока нет',
                child: Icon(Icons.image_outlined),
              )
            : Image.asset(
                path,
                fit: BoxFit.cover,
                semanticLabel: 'Фото породы $name',
              ),
      ),
    );
  }
}
