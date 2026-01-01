import 'package:flutter/material.dart';
import 'package:video_to_audio/services/conversion_service.dart';
import 'package:video_to_audio/services/player_service.dart';
import 'package:video_to_audio/models/conversion_job.dart';
import 'package:video_to_audio/screens/processing_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'package:just_audio/just_audio.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Converted Audio",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<ConversionJob>>(
        stream: ConversionService().jobsStream,
        initialData: ConversionService().jobs,
        builder: (context, snapshot) {
          final jobs = snapshot.data ?? [];
          final displayedJobs = jobs.reversed.where((j) => j.status == ConversionStatus.completed || j.status == ConversionStatus.running || j.status == ConversionStatus.failed).toList();

          return Column(
            children: [
              _buildSearchAndFilters(),
              Expanded(
                child: displayedJobs.isEmpty
                    ? Center(
                        child: Text(
                          "No files yet",
                          style: TextStyle(color: Colors.white.withOpacity(0.3)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: displayedJobs.length,
                        itemBuilder: (context, index) {
                          final job = displayedJobs[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: _buildAudioFileItem(
                              context,
                              job: job,
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 80), // Space for mini player
            ],
          );
        }
      ),
      bottomSheet: _buildMiniPlayer(),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              decoration: InputDecoration(
                icon: const Icon(Icons.search, color: Colors.white24),
                hintText: "Search files...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip("Date Added", isSelected: true, hasDropdown: true),
                const SizedBox(width: 8),
                _buildFilterChip("Name"),
                const SizedBox(width: 8),
                _buildFilterChip("Size"),
                const SizedBox(width: 8),
                _buildFilterChip("Format"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, {bool isSelected = false, bool hasDropdown = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF3B82F6) : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white60,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          if (hasDropdown) ...[
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.white),
          ],
        ],
      ),
    );
  }

  Widget _buildAudioFileItem(
    BuildContext context, {
    required ConversionJob job,
  }) {
    final bool isCompleted = job.status == ConversionStatus.completed;
    final bool isFailed = job.status == ConversionStatus.failed;
    final IconData icon = isFailed ? Icons.error_outline : Icons.music_note;

    return StreamBuilder<PlayerState>(
      stream: PlayerService().playerStateStream,
      builder: (context, snapshot) {
        final playerState = snapshot.data;
        final bool isCurrent = PlayerService().currentJobId == job.id;
        final bool isPlaying = isCurrent && (playerState?.playing ?? false);

        return GestureDetector(
          onTap: () {
            if (isCompleted) {
              PlayerService().play(job.id, job.outputPath);
            } else if (!isFailed) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ProcessingScreen(jobId: job.id)),
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: isCurrent ? Border.all(color: const Color(0xFF3B82F6).withOpacity(0.5), width: 1) : null,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isFailed ? Colors.redAccent.withOpacity(0.1) : (isCurrent ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.white.withOpacity(0.05)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause : (isCompleted ? Icons.play_arrow : icon), 
                    color: isFailed ? Colors.redAccent : (isCompleted ? const Color(0xFF3B82F6) : Colors.white60)
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              job.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              job.outputPath.split('.').last.toUpperCase(),
                              style: const TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.bold, fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            isFailed ? "Error" : (isCompleted ? "Completed" : job.status.name.toUpperCase()),
                            style: TextStyle(
                              color: isFailed ? Colors.redAccent : Colors.white.withOpacity(0.4), 
                              fontSize: 12
                            ),
                          ),
                          if (job.fileSize != null) ...[
                            const SizedBox(width: 8),
                            Text("•", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
                            const SizedBox(width: 8),
                            Text(job.fileSize!, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
                          ]
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                if (isCompleted) ...[
                  GestureDetector(
                    onTap: () async {
                       final result = await Share.shareXFiles([XFile(job.outputPath)], text: job.fileName);
                       if (result.status == ShareResultStatus.success && context.mounted) {
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Shared successfully")));
                       }
                    },
                    child: Icon(Icons.share_outlined, color: Colors.white.withOpacity(0.4), size: 20),
                  ),
                  const SizedBox(width: 16),
                ] else if (!isFailed) ...[
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3B82F6)),
                  ),
                  const SizedBox(width: 16),
                ],
                GestureDetector(
                  onTap: () async {
                    final success = await ConversionService().saveToDownloads(job);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(success ? "Saved to Downloads" : "Failed to save file")),
                      );
                    }
                  },
                  child: Icon(Icons.download, color: Colors.white.withOpacity(0.4), size: 20),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Delete File"),
                        content: const Text("Are you sure you want to delete this converted audio?"),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      if (isCurrent) await PlayerService().stop();
                      await ConversionService().deleteJob(job.id);
                    }
                  },
                  child: Icon(Icons.delete_outline, color: Colors.white.withOpacity(0.4), size: 20),
                ),
              ],
            ),
          ),
        );
      }
    );
  }

  Widget _buildMiniPlayer() {
    return StreamBuilder<PlayerState>(
      stream: PlayerService().playerStateStream,
      builder: (context, snapshot) {
        final playerState = snapshot.data;
        final jobId = PlayerService().currentJobId;
        if (jobId == null) return const SizedBox.shrink();

        return StreamBuilder<List<ConversionJob>>(
          stream: ConversionService().jobsStream,
          builder: (context, jobsSnapshot) {
            final jobs = jobsSnapshot.data ?? [];
            final job = jobs.where((j) => j.id == jobId).firstOrNull ?? jobs.lastOrNull;
            if (job == null) return const SizedBox.shrink();

            final isPlaying = playerState?.playing ?? false;

            return Container(
              height: 100,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.music_note_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                            ),
                            const SizedBox(height: 2),
                            StreamBuilder<Duration>(
                              stream: PlayerService().positionStream,
                              builder: (context, posSnapshot) {
                                final position = posSnapshot.data ?? Duration.zero;
                                return Text(
                                  "${_formatDuration(position)} Playing",
                                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                                );
                              }
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => PlayerService().play(job.id, job.outputPath),
                        icon: Icon(isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: const Color(0xFF3B82F6), size: 40),
                      ),
                      IconButton(
                        onPressed: () => PlayerService().stop(),
                        icon: Icon(Icons.close, color: Colors.white.withOpacity(0.4)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}
