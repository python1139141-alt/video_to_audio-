package com.example.video_to_audio

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaMetadataRetriever
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.video_to_audio/video_converter"
    private var isCancelled = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "extractAudio" -> {
                    val inputPath = call.argument<String>("inputPath")
                    val outputPath = call.argument<String>("outputPath")
                    val trimStart = call.argument<Number>("trimStart")?.toLong()
                    val trimEnd = call.argument<Number>("trimEnd")?.toLong()
                    val jobId = call.argument<String>("jobId")
                    if (inputPath != null && outputPath != null) {
                        isCancelled = false
                        // Run on background thread
                        Thread {
                            try {
                                val success = extractAudioTrack(inputPath, outputPath, trimStart, trimEnd, jobId, channel)
                                runOnUiThread {
                                    if (isCancelled) {
                                        result.error("CANCELLED", "Extraction was cancelled", null)
                                    } else if (success) {
                                        result.success(null)
                                    } else {
                                        result.error("EXTRACTION_FAILED", "Could not extract audio track", null)
                                    }
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("EXCEPTION", e.message, null)
                                }
                            }
                        }.start()
                    } else {
                        result.error("INVALID_ARGUMENTS", "Path is null", null)
                    }
                }
                "getVideoDuration" -> {
                    val inputPath = call.argument<String>("inputPath")
                    if (inputPath != null) {
                        try {
                            val retriever = MediaMetadataRetriever()
                            retriever.setDataSource(inputPath)
                            val duration = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                            retriever.release()
                            result.success(duration?.toLong() ?: 0L)
                        } catch (e: Exception) {
                            result.error("METADATA_ERROR", e.message, null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENTS", "Path is null", null)
                    }
                }
                "cancelExtraction" -> {
                    isCancelled = true
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun extractAudioTrack(inputPath: String, outputPath: String, trimStart: Long?, trimEnd: Long?, jobId: String?, channel: MethodChannel): Boolean {
        val extractor = MediaExtractor()
        extractor.setDataSource(inputPath)

        var audioTrackIndex = -1
        var totalDuration: Long = 0
        for (i in 0 until extractor.trackCount) {
            val format = extractor.getTrackFormat(i)
            val mime = format.getString(MediaFormat.KEY_MIME)
            if (mime?.startsWith("audio/") == true) {
                audioTrackIndex = i
                totalDuration = format.getLong(MediaFormat.KEY_DURATION)
                break
            }
        }

        if (audioTrackIndex == -1) {
            extractor.release()
            return false
        }

        extractor.selectTrack(audioTrackIndex)
        val audioFormat = extractor.getTrackFormat(audioTrackIndex)

        val startUs = trimStart ?: 0L
        val endUs = if (trimEnd != null && trimEnd > 0) trimEnd else totalDuration

        // Seek to trim start
        if (startUs > 0) {
            extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        }

        val muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        val writeAudioTrackIndex = muxer.addTrack(audioFormat)
        muxer.start()

        val bufferSize = audioFormat.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 1024 * 1024)
        val buffer = ByteBuffer.allocate(bufferSize)
        val bufferInfo = MediaCodec.BufferInfo()

        val rangeTotal = endUs - startUs
        var lastReportedProgress = 0.0

        try {
            while (!isCancelled) {
                bufferInfo.offset = 0
                bufferInfo.size = extractor.readSampleData(buffer, 0)
                if (bufferInfo.size < 0) {
                    break
                }
                
                val currentSampleTime = extractor.sampleTime
                if (currentSampleTime > endUs) {
                    break
                }

                // Adjust presentation time so it starts at 0 if trimmed
                bufferInfo.presentationTimeUs = currentSampleTime - startUs
                if (bufferInfo.presentationTimeUs < 0) {
                    // Skip samples before trim start if seekTo was loose
                    extractor.advance()
                    continue
                }

                bufferInfo.flags = extractor.sampleFlags
                muxer.writeSampleData(writeAudioTrackIndex, buffer, bufferInfo)
                
                // Report progress
                if (jobId != null && rangeTotal > 0) {
                    val progress = (currentSampleTime - startUs).toDouble() / rangeTotal.toDouble()
                    if (progress - lastReportedProgress > 0.05) {
                        lastReportedProgress = progress
                        runOnUiThread {
                            channel.invokeMethod("updateProgress", mapOf("jobId" to jobId, "progress" to progress))
                        }
                    }
                }

                extractor.advance()
            }
            
            // Final 100% report
            if (jobId != null && !isCancelled) {
                runOnUiThread {
                    channel.invokeMethod("updateProgress", mapOf("jobId" to jobId, "progress" to 1.0))
                }
            }
        } finally {
            try {
                muxer.stop()
            } catch (e: Exception) {}
            muxer.release()
            extractor.release()
        }
        return !isCancelled
    }
}
