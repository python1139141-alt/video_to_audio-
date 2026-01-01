import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_to_audio/services/conversion_service.dart';
import 'package:video_to_audio/models/conversion_job.dart';
import 'package:video_to_audio/screens/processing_screen.dart';
import 'package:video_to_audio/screens/settings_screen.dart';
import 'package:video_to_audio/navigation/main_navigation.dart';
import 'package:video_to_audio/services/player_service.dart';
import 'package:just_audio/just_audio.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Converter",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              // Navigate to the settings tab
              final state = context.findAncestorStateOfType<MainNavigationState>();
              if (state != null) {
                state.setIndex(2);
              }
            },
            icon: const Icon(Icons.settings_outlined, color: Colors.white70),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<ConversionJob>>(
        stream: ConversionService().jobsStream,
        initialData: ConversionService().jobs,
        builder: (context, snapshot) {
          final jobs = snapshot.data ?? [];
          final recentJobs = jobs.reversed.take(5).toList();

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDropZone(context),
                  const SizedBox(height: 32),
                  _buildRecentHeader(context),
                  const SizedBox(height: 16),
                  if (recentJobs.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40.0),
                        child: Text(
                          "No recent conversions",
                          style: TextStyle(color: Colors.white.withOpacity(0.3)),
                        ),
                      ),
                    )
                  else
                    ...recentJobs.map((job) => Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _buildRecentConversionItem(
                        context,
                        job: job,
                      ),
                    )),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDropZone(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFF1E293B).withOpacity(0.3),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1.5,
                ),
              ),
            ),
          ),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.video_file,
                  color: Color(0xFF3B82F6),
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "Tap to Import Video",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Convert videos from your gallery to\nhigh quality audio instantly.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                  FilePickerResult? result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['mp4', 'mkv', 'mov', 'avi', 'flv', 'wmv'],
                  );

                  if (result != null && result.files.single.path != null) {
                    final path = result.files.single.path!;
                    final extension = path.split('.').last.toLowerCase();
                    final videoExtensions = ['mp4', 'mkv', 'mov', 'avi', 'flv', 'wmv'];
                    
                    if (!videoExtensions.contains(extension)) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Please select a valid video file")),
                        );
                      }
                      return;
                    }

                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SettingsScreen(
                            videoPath: result.files.single.path!,
                            videoName: result.files.single.name,
                            videoSize: result.files.single.size,
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text("Select Video"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(200, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildTag("MP4"),
                  const SizedBox(width: 8),
                  _buildTag("MOV"),
                  const SizedBox(width: 8),
                  _buildTag("MKV"),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildRecentHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Recent Conversions",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: () {
            // Ideally this would switch the tab, but for now we can just show a toast
            // or if we had a controller we'd use it.
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Switch to Files tab to see all"))
            );
          },
          child: const Text(
            "See All",
            style: TextStyle(color: Color(0xFF3B82F6)),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentConversionItem(
    BuildContext context, {
    required ConversionJob job,
  }) {
    final bool isCompleted = job.status == ConversionStatus.completed;
    final Color iconColor = isCompleted ? Colors.indigoAccent : Colors.orangeAccent;
    final IconData icon = isCompleted ? Icons.music_note : Icons.sync;

    return GestureDetector(
      onTap: () async {
        if (isCompleted) {
          PlayerService().play(job.id, job.outputPath);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProcessingScreen(jobId: job.id),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        job.outputPath.split('.').last.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF3B82F6),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "•",
                        style: TextStyle(color: Colors.white.withOpacity(0.4)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isCompleted ? "Completed" : job.status.name.toUpperCase(),
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 12,
                        ),
                      ),
                      if (job.status == ConversionStatus.running) ...[
                        const SizedBox(width: 8),
                        Text(
                          "•",
                          style: TextStyle(color: Colors.white.withOpacity(0.4)),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "${(job.progress * 100).toInt()}%",
                          style: const TextStyle(
                            color: Color(0xFF3B82F6),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Colors.white.withOpacity(0.2),
            ),
          ],
        ),
      ),
    );
  }
}
