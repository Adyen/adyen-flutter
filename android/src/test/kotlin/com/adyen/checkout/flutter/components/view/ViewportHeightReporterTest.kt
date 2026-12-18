package com.adyen.checkout.flutter.components.view

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

class ViewportHeightReporterTest {
    private val heights = mutableListOf<Int>()
    private val reporter = ViewportHeightReporter { heights.add(it) }

    @Test
    fun `report initial height and changes when errors appear and clear`() {
        listOf(580, 580, 700, 700, 580).forEach { reporter.report(it, 2f) }

        assertEquals(listOf(290, 350, 290), heights)
    }

    @Test
    fun `round up fractional heights and ignore invalid or equivalent measurements`() {
        listOf(0, 751, -1, 0, 752).forEach { reporter.report(it, 2.5f) }

        assertEquals(listOf(301), heights)
    }

    @Test
    fun `report the same height again after reset`() {
        reporter.report(580, 2f)
        reporter.reset()
        reporter.report(580, 2f)

        assertEquals(listOf(290, 290), heights)
    }
}
