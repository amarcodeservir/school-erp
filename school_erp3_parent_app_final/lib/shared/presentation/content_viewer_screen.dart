// lib/shared/presentation/content_viewer_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:photo_view/photo_view.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/core/api/api_client.dart';
import 'package:school_erp_parent_app/core/error/error_handler.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';

class ContentViewerScreen extends StatefulWidget {
  final String title;
  final String content;
  final String type; // 'file', 'link', 'text', 'youtube'

  const ContentViewerScreen({
    super.key,
    required this.title,
    required this.content,
    required this.type,
  });

  @override
  State<ContentViewerScreen> createState() => _ContentViewerScreenState();
}

class _ContentViewerScreenState extends State<ContentViewerScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  YoutubePlayerController? _youtubeController;

  bool _isPdf = false;
  bool _isImage = false;
  bool _isVideo = false;
  bool _isYoutube = false;
  late String _resolvedUrl;

  @override
  void initState() {
    super.initState();
    // Allow both portrait and landscape for this screen
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _resolveAndDetect();
    if (_isPdf) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openPdfExternally();
      });
    }
  }

  void _resolveAndDetect() {
    _resolvedUrl = widget.content;
    
    // Auto-resolve relative paths
    if (!_resolvedUrl.startsWith('http')) {
      _resolvedUrl = AppConfig.getImageUrl(_resolvedUrl);
    }

    final String contentLower = _resolvedUrl.toLowerCase();
    final uri = Uri.tryParse(_resolvedUrl);
    final path = uri?.path.toLowerCase() ?? contentLower;
    
    if (widget.type == 'youtube' || contentLower.contains('youtube.com') || contentLower.contains('youtu.be')) {
      _isYoutube = true;
      final videoId = YoutubePlayer.convertUrlToId(_resolvedUrl);
      if (videoId != null) {
        _youtubeController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
        );
      }
    } else if (path.endsWith('.pdf')) {
      _isPdf = true;
    } else if (path.endsWith('.jpg') || 
               path.endsWith('.jpeg') || 
               path.endsWith('.png') || 
               path.endsWith('.gif') || 
               path.endsWith('.webp')) {
      _isImage = true;
    } else if (path.endsWith('.mp4') || 
               path.endsWith('.mov') || 
               path.endsWith('.avi') ||
               path.endsWith('.mkv')) {
      _isVideo = true;
      _initVideo();
    }
  }

  Future<void> _openPdfExternally() async {
    final uri = Uri.parse(_resolvedUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error launching PDF externally: $e');
    }
  }

  Future<void> _initVideo() async {
    _videoController = VideoPlayerController.networkUrl(Uri.parse(_resolvedUrl));
    try {
      await _videoController!.initialize();
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        aspectRatio: _videoController!.value.aspectRatio,
        allowFullScreen: true,
        fullScreenByDefault: false,
        deviceOrientationsAfterFullScreen: [DeviceOrientation.portraitUp],
        // Allow auto-rotation during playback
        deviceOrientationsOnEnterFullScreen: [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
      );
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error initializing video: $e');
    }
  }

  @override
  void dispose() {
    // Reset orientation to portrait when leaving
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    _videoController?.dispose();
    _chewieController?.dispose();
    _youtubeController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18), // titleLarge-adjacent for content viewer header
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isPdf) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.picture_as_pdf_rounded, size: 64, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(
                widget.title.isNotEmpty ? widget.title : 'PDF Document',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap below to open the PDF document in your device\'s PDF viewer or browser.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _openPdfExternally,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Open PDF Document'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_isImage) {
      return PhotoView(
        imageProvider: NetworkImage(_resolvedUrl),
        backgroundDecoration: const BoxDecoration(color: Colors.black),
      );
    } else if (_isYoutube && _youtubeController != null) {
      return YoutubePlayerBuilder(
        player: YoutubePlayer(
          controller: _youtubeController!,
          showVideoProgressIndicator: true,
        ),
        builder: (context, player) => Center(child: player),
      );
    } else if (_isVideo) {
      if (_chewieController != null && _chewieController!.videoPlayerController.value.isInitialized) {
        return Container(
          color: Colors.black,
          child: Chewie(controller: _chewieController!),
        );
      } else {
        return const Center(child: CircularProgressIndicator());
      }
    } else {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.insert_drive_file_rounded, size: 64, color: Colors.blueGrey),
              const SizedBox(height: 16),
              Text(
                widget.title.isNotEmpty ? widget.title : 'Attachment File',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'This file type cannot be previewed directly inside the app. You can open or download it externally.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () async {
                  final uri = Uri.parse(_resolvedUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not open file URL.')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.download_rounded),
                label: const Text('Open / Download File'),
              ),
            ],
          ),
        ),
      );
    }
  }
}
