import 'package:flutter/material.dart';
import '../models/tag.dart';

class TagChipWidget extends StatelessWidget {
  final Tag tag;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const TagChipWidget({
    super.key,
    required this.tag,
    this.selected = false,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text(
          tag.name,
          style: TextStyle(
            color: selected ? Colors.white : tag.color,
            fontSize: 12,
          ),
        ),
        backgroundColor: selected ? tag.color : tag.color.withOpacity(0.1),
        side: BorderSide(color: tag.color.withOpacity(0.3)),
        deleteIcon: onDelete != null
            ? Icon(Icons.close, size: 16, color: selected ? Colors.white : tag.color)
            : null,
        onDeleted: onDelete,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
