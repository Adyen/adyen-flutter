package com.adyen.checkout.flutter.utils

import android.app.Activity
import com.adyen.checkout.dropin.DropInRedirectHandlingActivity
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

internal class RedirectRouterTest {
    private class HostActivity : Activity()

    @AfterTest
    fun tearDown() {
        RedirectRouter.hostActivity = null
        RedirectRouter.isDropInActive = false
    }

    @Test
    fun `returns go to the host activity while Drop-in is closed`() {
        RedirectRouter.hostActivity = HostActivity::class.java

        assertEquals(HostActivity::class.java, RedirectRouter.target)
    }

    @Test
    fun `returns go to Drop-in while it is open`() {
        RedirectRouter.hostActivity = HostActivity::class.java
        RedirectRouter.isDropInActive = true

        assertEquals(DropInRedirectHandlingActivity::class.java, RedirectRouter.target)
    }

    @Test
    fun `there is no target without a host activity`() {
        assertNull(RedirectRouter.target)
    }
}
