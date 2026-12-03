package com.example.opencvface

import android.content.Context
import android.graphics.Bitmap
import android.graphics.RectF
import android.util.Log
import org.opencv.android.OpenCVLoader
import org.opencv.android.Utils
import org.opencv.core.Mat
import org.opencv.core.MatOfRect
import org.opencv.core.Point
import org.opencv.core.Scalar
import org.opencv.core.Size
import org.opencv.imgproc.Imgproc
import org.opencv.objdetect.CascadeClassifier
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

data class PhotoDetectionResult(
    val processedBitmap: Bitmap,
    val faceCount: Int,
    val inferenceTimeMs: Long
)

data class LiveDetectionResult(
    val boxesInFrameCoords: List<RectF>,
    val frameWidth: Int,
    val frameHeight: Int,
    val inferenceTimeMs: Long
)

class FaceDetectorHelper(context: Context) {

    private var cascadeClassifier: CascadeClassifier? = null

    val isReady: Boolean
        get() = cascadeClassifier != null

    init {
        try {
            val loaded = OpenCVLoader.initLocal()
            if (loaded) {
                val cascadeFile = File(context.cacheDir, "haarcascade_frontalface_default.xml")
                if (!cascadeFile.exists() || cascadeFile.length() == 0L) {
                    context.resources.openRawResource(R.raw.haarcascade_frontalface_default).use { input ->
                        cascadeFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    }
                }
                val classifier = CascadeClassifier(cascadeFile.absolutePath)
                if (!classifier.empty()) {
                    cascadeClassifier = classifier
                } else {
                    Log.e(TAG, "CascadeClassifier loaded empty XML")
                }
            } else {
                Log.e(TAG, "OpenCVLoader.initLocal() failed")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize OpenCV FaceDetectorHelper", e)
        }
    }

    /**
     * Nhận diện khuôn mặt trên ảnh tĩnh và vẽ khung trực tiếp bằng OpenCV.
     */
    @Synchronized
    fun detectOnPhoto(source: Bitmap): PhotoDetectionResult {
        val startMs = System.currentTimeMillis()
        val outputBitmap = source.copy(Bitmap.Config.ARGB_8888, true)
        val classifier = cascadeClassifier
            ?: return PhotoDetectionResult(outputBitmap, 0, 0L)

        val rgbaMat = Mat()
        val grayMat = Mat()
        val faces = MatOfRect()

        try {
            Utils.bitmapToMat(outputBitmap, rgbaMat)
            Imgproc.cvtColor(rgbaMat, grayMat, Imgproc.COLOR_RGBA2GRAY)
            Imgproc.equalizeHist(grayMat, grayMat)

            val minSide = minOf(grayMat.cols(), grayMat.rows())
            val minFaceSize = max(30.0, minSide * 0.07)

            classifier.detectMultiScale(
                grayMat,
                faces,
                1.1,
                5,
                0,
                Size(minFaceSize, minFaceSize),
                Size()
            )

            val detectedRects = faces.toArray()
            val thickness = max(3, (minSide * 0.006).roundToInt())
            val fontScale = max(0.6, minSide / 900.0)

            detectedRects.forEachIndexed { index, rect ->
                Imgproc.rectangle(
                    rgbaMat,
                    Point(rect.x.toDouble(), rect.y.toDouble()),
                    Point((rect.x + rect.width).toDouble(), (rect.y + rect.height).toDouble()),
                    Scalar(0.0, 230.0, 118.0, 255.0),
                    thickness
                )
                val labelY = max(24.0, rect.y.toDouble() - 10.0)
                Imgproc.putText(
                    rgbaMat,
                    "Face #${index + 1}",
                    Point(rect.x.toDouble(), labelY),
                    Imgproc.FONT_HERSHEY_SIMPLEX,
                    fontScale,
                    Scalar(0.0, 230.0, 118.0, 255.0),
                    max(2, thickness - 1)
                )
            }

            Utils.matToBitmap(rgbaMat, outputBitmap)
            val elapsed = System.currentTimeMillis() - startMs
            return PhotoDetectionResult(
                processedBitmap = outputBitmap,
                faceCount = detectedRects.size,
                inferenceTimeMs = elapsed
            )
        } finally {
            rgbaMat.release()
            grayMat.release()
            faces.release()
        }
    }

    /**
     * Nhận diện khuôn mặt cho luồng Camera theo thời gian thực.
     */
    @Synchronized
    fun detectLiveFrame(uprightFrame: Bitmap, mirrorHorizontally: Boolean): LiveDetectionResult {
        val startMs = System.currentTimeMillis()
        val w = uprightFrame.width
        val h = uprightFrame.height
        val classifier = cascadeClassifier
            ?: return LiveDetectionResult(emptyList(), w, h, 0L)

        if (w <= 0 || h <= 0) {
            return LiveDetectionResult(emptyList(), w, h, 0L)
        }

        val rgbaMat = Mat()
        val grayMat = Mat()
        val faces = MatOfRect()

        try {
            Utils.bitmapToMat(uprightFrame, rgbaMat)
            Imgproc.cvtColor(rgbaMat, grayMat, Imgproc.COLOR_RGBA2GRAY)
            Imgproc.equalizeHist(grayMat, grayMat)

            val minSide = minOf(w, h)
            val minFaceSize = max(24.0, minSide * 0.12)

            classifier.detectMultiScale(
                grayMat,
                faces,
                1.15,
                5,
                0,
                Size(minFaceSize, minFaceSize),
                Size()
            )

            val boxes = faces.toArray().map { rect ->
                val left = if (mirrorHorizontally) {
                    (w - (rect.x + rect.width)).toFloat()
                } else {
                    rect.x.toFloat()
                }
                val right = left + rect.width.toFloat()
                RectF(
                    left.coerceIn(0f, w.toFloat()),
                    rect.y.toFloat().coerceIn(0f, h.toFloat()),
                    right.coerceIn(0f, w.toFloat()),
                    (rect.y + rect.height).toFloat().coerceIn(0f, h.toFloat())
                )
            }
            val elapsed = System.currentTimeMillis() - startMs
            return LiveDetectionResult(
                boxesInFrameCoords = boxes,
                frameWidth = w,
                frameHeight = h,
                inferenceTimeMs = elapsed
            )
        } finally {
            rgbaMat.release()
            grayMat.release()
            faces.release()
        }
    }

    companion object {
        private const val TAG = "FaceDetectorHelper"
    }
}
