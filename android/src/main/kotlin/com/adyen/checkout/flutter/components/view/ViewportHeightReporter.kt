package com.adyen.checkout.flutter.components.view

import kotlin.math.ceil

internal class ViewportHeightReporter(
    private val onResize: (Int) -> Unit,
) {
    private var lastReportedHeight: Int? = null

    fun report(
        measuredHeight: Int,
        density: Float
    ) {
        val height = ceil(measuredHeight / density).toInt()
        if (height > 0 && height != lastReportedHeight) {
            lastReportedHeight = height
            onResize(height)
        }
    }

    fun reset() {
        lastReportedHeight = null
    }
}
