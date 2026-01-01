import 'package:flutter/material.dart';
import 'package:video_to_audio/services/conversion_service.dart';
import 'package:video_to_audio/screens/processing_screen.dart';
import 'package:video_to_audio/models/conversion_job.dart';

import 'package:video_to_audio/navigation/main_navigation.dart';

class SettingsScreen extends StatefulWidget {
  final String? videoPath;
  final String? videoName;
  final int? videoSize;
  final String? videoDuration;

  const SettingsScreen({
    super.key,
    this.videoPath,
    this.videoName,
    this.videoSize,
    this.videoDuration,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedFormat = "M4A";
  String _selectedQuality = "High Quality";
  RangeValues _trimRange = const RangeValues(0, 1);
  double _totalDurationSeconds = 0; // Default to 0 while loading

  @override
  void initState() {
    super.initState();
    if (widget.videoPath != null) {
      _loadVideoDuration();
    }
  }

  Future<void> _loadVideoDuration() async {
    final duration = await ConversionService().getVideoDuration(widget.videoPath!);
    if (mounted) {
      setState(() {
        _totalDurationSeconds = duration;
        _trimRange = RangeValues(0, duration);
      });
    }
  }

  String _formatTime(double seconds) {
    if (seconds.isNaN || seconds.isInfinite) return "0:00";
    int minutes = (seconds / 60).floor();
    int secs = (seconds % 60).floor();
    return "$minutes:${secs.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
               final state = context.findAncestorStateOfType<MainNavigationState>();
               if (state != null) {
                 state.setIndex(0);
               }
            }
          },
        ),
        title: const Text(
          "Conversion Settings",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildVideoPreviewCard(),
              const SizedBox(height: 32),
              _buildSectionTitle("Output Format"),
              const SizedBox(height: 16),
              _buildFormatSelector(),
              const SizedBox(height: 32),
              _buildSectionTitle("Audio Quality"),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildQualityCard(
                      "Standard",
                      "128 kbps",
                      Icons.waves,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildQualityCard(
                      "High Quality",
                      "256 kbps",
                      Icons.hd_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle("Trim Audio"),
                  TextButton(
                    onPressed: () => setState(() {
                      _trimRange = RangeValues(0, _totalDurationSeconds);
                    }),
                    child: const Text(
                      "Reset Range",
                      style: TextStyle(color: Color(0xFF3B82F6)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTrimSection(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomAction(),
    );
  }

  Widget _buildVideoPreviewCard() {
    if (widget.videoPath == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: Text(
            "Select a video to see settings",
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }
    String fileSizeStr = "${((widget.videoSize ?? 0) / (1024 * 1024)).toStringAsFixed(1)} MB";
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 100,
              height: 70,
              color: Colors.black26,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.play_circle_fill, color: Colors.white.withOpacity(0.8), size: 32),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.videoName ?? "Unknown Video",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.white.withOpacity(0.4)),
                    const SizedBox(width: 4),
                    Text(
                      _formatTime(_totalDurationSeconds),
                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.sd_storage_outlined, size: 14, color: Colors.white.withOpacity(0.4)),
                    const SizedBox(width: 4),
                    Text(
                      fileSizeStr,
                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildFormatSelector() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: ["MP3", "M4A", "WAV"].map((format) {
          bool isSelected = _selectedFormat == format;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedFormat = format),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF334155) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  format,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFF3B82F6) : Colors.white60,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQualityCard(String title, String subtitle, IconData icon) {
    bool isSelected = _selectedQuality == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedQuality = title),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: isSelected ? const Color(0xFF3B82F6) : Colors.white60),
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: isSelected ? const Color(0xFF3B82F6) : Colors.white24,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
            ),
            Text(
              subtitle,
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrimSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: _totalDurationSeconds == 0
          ? const Center(child: Padding(
              padding: EdgeInsets.all(20.0),
              child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
            ))
          : Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTimeLabel(_formatTime(_trimRange.start)),
                    _buildTimeLabel(_formatTime(_trimRange.end)),
                  ],
                ),
                RangeSlider(
                  values: _trimRange,
                  min: 0,
                  max: _totalDurationSeconds > 0 ? _totalDurationSeconds : 1.0,
                  activeColor: const Color(0xFF3B82F6),
                  inactiveColor: Colors.white.withOpacity(0.05),
                  onChanged: (values) => setState(() => _trimRange = values),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTimeInput("Start Time", _formatTime(_trimRange.start)),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text("-", style: TextStyle(color: Colors.white24)),
                    ),
                    Expanded(
                      child: _buildTimeInput("End Time", _formatTime(_trimRange.end)),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildTimeLabel(String time) {
    return Text(
      time,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
    );
  }

  Widget _buildTimeInput(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Center(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Estimated Output Size",
                style: TextStyle(color: Colors.white.withOpacity(0.6)),
              ),
              Text(
                "~ ${((widget.videoSize ?? 0) / (1024 * 1024) * 0.15).toStringAsFixed(1)} MB",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: widget.videoPath == null ? null : () async {
              final job = await ConversionService().convert(
                widget.videoPath!,
                format: _selectedFormat.toLowerCase(),
                trimStart: _trimRange.start,
                trimEnd: _trimRange.end,
                quality: _selectedQuality,
              );
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProcessingScreen(jobId: job.id),
                  ),
                );
              }
            },
            icon: const Icon(Icons.music_note),
            label: const Text("Convert to Audio"),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
