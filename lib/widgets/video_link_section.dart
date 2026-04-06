import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class VideoLinkSection extends StatefulWidget {
  final String? videoUrl;
  final ValueChanged<String?> onVideoUrlChanged;

  const VideoLinkSection({
    super.key,
    this.videoUrl,
    required this.onVideoUrlChanged,
  });

  @override
  State<VideoLinkSection> createState() => _VideoLinkSectionState();
}

class _VideoLinkSectionState extends State<VideoLinkSection> {
  late TextEditingController _controller;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.videoUrl ?? '');
  }

  @override
  void didUpdateWidget(VideoLinkSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl && !_isEditing) {
      _controller.text = widget.videoUrl ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openVideo() async {
    final url = widget.videoUrl;
    if (url == null || url.isEmpty) return;

    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this URL')),
        );
      }
    }
  }

  void _saveUrl() {
    final url = _controller.text.trim();
    widget.onVideoUrlChanged(url.isEmpty ? null : url);
    setState(() => _isEditing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.play_circle_outline, size: 20),
              const SizedBox(width: 8),
              Text('Video Link',
                  style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          if (_isEditing || (widget.videoUrl == null || widget.videoUrl!.isEmpty))
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Paste YouTube or video URL...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.url,
                    onSubmitted: (_) => _saveUrl(),
                    onTap: () => setState(() => _isEditing = true),
                  ),
                ),
                if (_isEditing) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.check),
                    onPressed: _saveUrl,
                  ),
                ],
              ],
            )
          else
            InkWell(
              onTap: _openVideo,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_filled,
                        color: Colors.blue, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.videoUrl!,
                        style: const TextStyle(
                            color: Colors.blue, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () =>
                          setState(() => _isEditing = true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _controller.clear();
                        widget.onVideoUrlChanged(null);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
