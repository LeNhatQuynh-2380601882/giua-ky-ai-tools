package com.example.opencvface

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.view.View
import android.widget.Toast
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.example.opencvface.databinding.ActivityMainBinding
import org.opencv.core.Core
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.max

class MainActivity : AppCompatActivity() {

    private lateinit var binding: ActivityMainBinding
    private lateinit var faceDetector: FaceDetectorHelper
    private lateinit var workerExecutor: ExecutorService

    private var cameraProvider: ProcessCameraProvider? = null
    private var isCameraMode: Boolean = false
    private var useFrontCamera: Boolean = true

    private val pickPhotoLauncher = registerForActivityResult(
        ActivityResultContracts.PickVisualMedia()
    ) { uri: Uri? ->
        if (uri != null) {
            processSelectedPhoto(uri)
        }
    }

    private val cameraPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            startLiveCamera()
        } else {
            Toast.makeText(
                this,
                "Cần cấp quyền Camera để nhận diện trực tiếp",
                Toast.LENGTH_SHORT
            ).show()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)

        workerExecutor = Executors.newSingleThreadExecutor()
        faceDetector = FaceDetectorHelper(applicationContext)

        if (faceDetector.isReady) {
            binding.tvOpenCvStatus.text = "OpenCV ${Core.VERSION} • Haar Cascade sẵn sàng"
        } else {
            binding.tvOpenCvStatus.text = "Không thể khởi tạo OpenCV"
        }

        binding.btnPickPhoto.setOnClickListener {
            stopLiveCamera()
            pickPhotoLauncher.launch(
                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
            )
        }

        binding.btnLiveCamera.setOnClickListener {
            if (isCameraMode) {
                stopLiveCamera()
                binding.tvFaceCount.text = "Đã tắt Camera"
                binding.tvSubStatus.text = "Chọn ảnh hoặc nhấn Camera Trực Tiếp để tiếp tục"
            } else {
                requestAndStartCamera()
            }
        }

        binding.btnSwitchCamera.setOnClickListener {
            useFrontCamera = !useFrontCamera
            binding.faceOverlay.clear()
            if (isCameraMode) {
                bindCameraUseCases()
            }
        }
    }

    private fun processSelectedPhoto(uri: Uri) {
        binding.tvEmptyHint.visibility = View.GONE
        binding.cameraPreview.visibility = View.GONE
        binding.faceOverlay.visibility = View.GONE
        binding.btnSwitchCamera.visibility = View.GONE
        binding.ivResultPhoto.visibility = View.VISIBLE

        binding.tvFaceCount.text = "Đang xử lý ảnh..."
        binding.tvSubStatus.text = "OpenCV đang quét khuôn mặt..."

        workerExecutor.execute {
            try {
                val rawBitmap = loadBitmapFromUri(uri)
                val scaledBitmap = scaleDownIfNeeded(rawBitmap, maxDimension = 1280)
                val result = faceDetector.detectOnPhoto(scaledBitmap)

                runOnUiThread {
                    binding.ivResultPhoto.setImageBitmap(result.processedBitmap)
                    binding.tvFaceCount.text = "Phát hiện: ${result.faceCount} khuôn mặt"
                    binding.tvSubStatus.text =
                        "Xử lý trên ảnh tĩnh • ${result.inferenceTimeMs} ms"
                }
            } catch (e: Exception) {
                runOnUiThread {
                    binding.tvFaceCount.text = "Lỗi đọc ảnh"
                    binding.tvSubStatus.text = e.localizedMessage ?: "Không thể mở tệp ảnh"
                }
            }
        }
    }

    private fun requestAndStartCamera() {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED

        if (granted) {
            startLiveCamera()
        } else {
            cameraPermissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    private fun startLiveCamera() {
        isCameraMode = true
        binding.btnLiveCamera.text = "Tắt Camera"
        binding.btnSwitchCamera.visibility = View.VISIBLE
        binding.tvEmptyHint.visibility = View.GONE
        binding.ivResultPhoto.visibility = View.GONE
        binding.cameraPreview.visibility = View.VISIBLE
        binding.faceOverlay.visibility = View.VISIBLE
        binding.faceOverlay.clear()

        val future = ProcessCameraProvider.getInstance(this)
        future.addListener({
            cameraProvider = future.get()
            bindCameraUseCases()
        }, ContextCompat.getMainExecutor(this))
    }

    private fun bindCameraUseCases() {
        val provider = cameraProvider ?: return

        val preview = Preview.Builder().build().also {
            it.surfaceProvider = binding.cameraPreview.surfaceProvider
        }

        val imageAnalysis = ImageAnalysis.Builder()
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .build()

        val selector = if (useFrontCamera && provider.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)) {
            CameraSelector.DEFAULT_FRONT_CAMERA
        } else {
            CameraSelector.DEFAULT_BACK_CAMERA
        }
        val isFront = selector == CameraSelector.DEFAULT_FRONT_CAMERA

        imageAnalysis.setAnalyzer(workerExecutor) { imageProxy ->
            try {
                val rawBitmap = imageProxy.toBitmap()
                val rotation = imageProxy.imageInfo.rotationDegrees
                val uprightBitmap = rotateAndScale(rawBitmap, rotation, maxDim = 480)
                val result = faceDetector.detectLiveFrame(
                    uprightFrame = uprightBitmap,
                    mirrorHorizontally = isFront
                )

                runOnUiThread {
                    if (isCameraMode) {
                        binding.faceOverlay.updateFaces(
                            result.boxesInFrameCoords,
                            result.frameWidth,
                            result.frameHeight
                        )
                        val camLabel = if (isFront) "Camera trước" else "Camera sau"
                        binding.tvFaceCount.text =
                            "Phát hiện: ${result.boxesInFrameCoords.size} khuôn mặt"
                        binding.tvSubStatus.text =
                            "$camLabel • ${result.inferenceTimeMs} ms/khung hình"
                    }
                }
            } catch (_: Exception) {
            } finally {
                imageProxy.close()
            }
        }

        try {
            provider.unbindAll()
            provider.bindToLifecycle(this, selector, preview, imageAnalysis)
        } catch (e: Exception) {
            Toast.makeText(this, "Không thể mở Camera: ${e.message}", Toast.LENGTH_SHORT).show()
        }
    }

    private fun stopLiveCamera() {
        if (!isCameraMode) return
        isCameraMode = false
        cameraProvider?.unbindAll()
        binding.faceOverlay.clear()
        binding.cameraPreview.visibility = View.GONE
        binding.faceOverlay.visibility = View.GONE
        binding.btnSwitchCamera.visibility = View.GONE
        binding.btnLiveCamera.text = "Camera Trực Tiếp"
        if (binding.ivResultPhoto.drawable == null) {
            binding.tvEmptyHint.visibility = View.VISIBLE
        } else {
            binding.ivResultPhoto.visibility = View.VISIBLE
        }
    }

    private fun loadBitmapFromUri(uri: Uri): Bitmap {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val source = ImageDecoder.createSource(contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, _, _ ->
                decoder.isMutableRequired = true
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        } else {
            @Suppress("DEPRECATION")
            MediaStore.Images.Media.getBitmap(contentResolver, uri)
        }
    }

    private fun scaleDownIfNeeded(bitmap: Bitmap, maxDimension: Int): Bitmap {
        val maxSide = max(bitmap.width, bitmap.height)
        if (maxSide <= maxDimension) return bitmap
        val ratio = maxDimension.toFloat() / maxSide.toFloat()
        val targetW = max(1, (bitmap.width * ratio).toInt())
        val targetH = max(1, (bitmap.height * ratio).toInt())
        return Bitmap.createScaledBitmap(bitmap, targetW, targetH, true)
    }

    private fun rotateAndScale(bitmap: Bitmap, rotationDegrees: Int, maxDim: Int): Bitmap {
        val maxSide = max(bitmap.width, bitmap.height)
        val scale = if (maxSide > maxDim) maxDim.toFloat() / maxSide.toFloat() else 1f
        if (rotationDegrees == 0 && scale == 1f) return bitmap
        val matrix = Matrix().apply {
            if (scale != 1f) postScale(scale, scale)
            if (rotationDegrees != 0) postRotate(rotationDegrees.toFloat())
        }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    override fun onDestroy() {
        super.onDestroy()
        cameraProvider?.unbindAll()
        workerExecutor.shutdown()
    }
}
