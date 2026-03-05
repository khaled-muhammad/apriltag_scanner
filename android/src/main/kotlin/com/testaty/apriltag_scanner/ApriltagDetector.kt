package com.testaty.apriltag_scanner

import org.opencv.aruco.Aruco
import org.opencv.aruco.DetectorParameters
import org.opencv.aruco.Dictionary
import org.opencv.core.Mat
import org.opencv.core.MatOfPoint2f
import org.opencv.core.Point
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2

/**
 * AprilTag detector using OpenCV ArUco with tag36h11 dictionary.
 * Computes rotation from corners and maps to answer A/B/C/D.
 */
class ApriltagDetector {

    companion object {
        private const val MIN_CONFIDENCE = 0.5
        private const val MIN_MARKER_AREA = 100.0

        // Rotation to answer mapping (degrees):
        // 315°–45°   → A
        // 45°–135°   → B
        // 135°–225°  → C
        // 225°–315°  → D
        private fun rotationToAnswer(degrees: Double): String {
            val d = when {
                degrees < 0 -> degrees + 360
                degrees >= 360 -> degrees - 360
                else -> degrees
            }
            return when {
                d >= 315 || d < 45 -> "A"
                d in 45.0..134.99 -> "B"
                d in 135.0..224.99 -> "C"
                d in 225.0..314.99 -> "D"
                else -> "A"
            }
        }
    }

    private var dictionary: Dictionary? = null
    private var detectorParams: DetectorParameters? = null
    private var initialized = false

    fun initialize(): Boolean {
        if (initialized) return true
        return try {
            dictionary = Aruco.getPredefinedDictionary(Aruco.DICT_APRILTAG_36h11)
            detectorParams = DetectorParameters.create()
            initialized = true
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    fun detect(gray: Mat, frameWidth: Int, frameHeight: Int): List<MarkerResult> {
        val dict = dictionary ?: return emptyList()
        val params = detectorParams ?: return emptyList()
        if (!initialized) return emptyList()

        val results = mutableListOf<MarkerResult>()
        try {
            val corners = ArrayList<Mat>()
            val ids = Mat()
            Aruco.detectMarkers(gray, dict, corners, ids, params)

            val idCount = ids.rows()
            for (i in 0 until idCount) {
                val id = ids.get(i, 0)?.get(0)?.toInt() ?: continue
                if (i >= corners.size) break
                val cornerMat = MatOfPoint2f(corners[i])
                val pts = cornerMat.toArray()
                if (pts.size < 2) continue

                // Center
                val cx = pts.map { it.x }.average()
                val cy = pts.map { it.y }.average()

                // Rotation from first two corners: angle = atan2(p1.y - p0.y, p1.x - p0.x)
                val p0 = pts[0]
                val p1 = pts[1]
                val angle = atan2(p1.y - p0.y, p1.x - p0.x)
                var degrees = angle * 180 / PI
                if (degrees < 0) degrees += 360

                // Marker area for confidence (shoelace formula)
                val area = 0.5 * abs(
                    (pts[0].x * (pts[1].y - pts[2].y) +
                        pts[1].x * (pts[2].y - pts[0].y) +
                        pts[2].x * (pts[0].y - pts[1].y))
                )
                val sizeFactor = minOf(1.0, area / (frameWidth * frameHeight / 50.0))
                val rawConf = 0.7 + 0.3 * sizeFactor
                val confidence = maxOf(0.0, minOf(1.0, rawConf))

                if (confidence < MIN_CONFIDENCE || area < MIN_MARKER_AREA) continue

                val answer = rotationToAnswer(degrees)
                val normX = maxOf(0.0, minOf(1.0, cx / frameWidth))
                val normY = maxOf(0.0, minOf(1.0, cy / frameHeight))

                results.add(
                    MarkerResult(
                        id = id,
                        answer = answer,
                        rotation = degrees,
                        confidence = confidence,
                        x = normX,
                        y = normY
                    )
                )
            }
            ids.release()
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return results.sortedByDescending { it.confidence }
    }

    data class MarkerResult(
        val id: Int,
        val answer: String,
        val rotation: Double,
        val confidence: Double,
        val x: Double,
        val y: Double
    )
}
