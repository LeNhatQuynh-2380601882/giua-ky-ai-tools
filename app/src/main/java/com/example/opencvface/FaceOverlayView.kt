package com.example.opencvface

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.AttributeSet
import android.view.View
import kotlin.math.min

class FaceOverlayView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null
) : View(context, attrs) {

    private val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#00E676")
        style = Paint.Style.STROKE
        strokeWidth = 6f
    }

    private val labelBgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#CC004D25")
        style = Paint.Style.FILL
    }

    private val labelTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textSize = 34f
        isFakeBoldText = true
    }

    private var boxes: List<RectF> = emptyList()
    private var frameWidth: Int = 0
    private var frameHeight: Int = 0
    private val mappedRect = RectF()
    private val badgeRect = RectF()

    fun updateFaces(newBoxes: List<RectF>, sourceWidth: Int, sourceHeight: Int) {
        boxes = newBoxes
        frameWidth = sourceWidth
        frameHeight = sourceHeight
        postInvalidateOnAnimation()
    }

    fun clear() {
        boxes = emptyList()
        postInvalidateOnAnimation()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (boxes.isEmpty() || frameWidth <= 0 || frameHeight <= 0 || width <= 0 || height <= 0) {
            return
        }

        // Khớp tỷ lệ hiển thị FIT_CENTER của PreviewView
        val scale = min(width.toFloat() / frameWidth.toFloat(), height.toFloat() / frameHeight.toFloat())
        val offsetX = (width - frameWidth * scale) / 2f
        val offsetY = (height - frameHeight * scale) / 2f

        boxes.forEachIndexed { index, rect ->
            mappedRect.set(
                offsetX + rect.left * scale,
                offsetY + rect.top * scale,
                offsetX + rect.right * scale,
                offsetY + rect.bottom * scale
            )
            canvas.drawRoundRect(mappedRect, 16f, 16f, boxPaint)

            val label = "Face #${index + 1}"
            val textWidth = labelTextPaint.measureText(label)
            val badgeHeight = 44f
            val badgeTop = (mappedRect.top - badgeHeight - 4f).coerceAtLeast(0f)
            badgeRect.set(
                mappedRect.left,
                badgeTop,
                mappedRect.left + textWidth + 24f,
                badgeTop + badgeHeight
            )
            canvas.drawRoundRect(badgeRect, 10f, 10f, labelBgPaint)
            canvas.drawText(label, badgeRect.left + 12f, badgeRect.bottom - 11f, labelTextPaint)
        }
    }
}
