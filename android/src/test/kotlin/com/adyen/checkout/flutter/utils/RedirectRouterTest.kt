package com.adyen.checkout.flutter.utils

import android.app.Activity
import android.content.Intent
import android.net.Uri
import com.adyen.checkout.dropin.DropInRedirectHandlingActivity
import org.mockito.Mockito.RETURNS_SELF
import org.mockito.Mockito.any
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockConstruction
import org.mockito.Mockito.mockStatic
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertSame

internal class RedirectRouterTest {
    private class HostActivity : Activity()

    private val returnUrl = mock(Uri::class.java).also { `when`(it.toString()).thenReturn(RETURN_URL) }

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

    @Test
    fun `the host activity gets the return URL as an extra, so Flutter does not open it as a deep link`() {
        val intent = mock(Intent::class.java, RETURNS_SELF)

        RedirectRouter.addReturnUrl(intent, returnUrl)

        verify(intent).putExtra(RedirectRouter.EXTRA_RETURN_URL, RETURN_URL)
        verify(intent, never()).setData(any())
    }

    @Test
    fun `Drop-in gets the return URL as data`() {
        RedirectRouter.isDropInActive = true
        val intent = mock(Intent::class.java, RETURNS_SELF)

        RedirectRouter.addReturnUrl(intent, returnUrl)

        verify(intent).setAction(Intent.ACTION_VIEW)
        verify(intent).setData(returnUrl)
    }

    @Test
    fun `an intent with a return URL extra becomes a redirect return`() {
        val intent = mock(Intent::class.java)
        `when`(intent.getStringExtra(RedirectRouter.EXTRA_RETURN_URL)).thenReturn(RETURN_URL)
        val constructorArguments = mutableListOf<Any?>()

        mockStatic(Uri::class.java).use { uri ->
            uri.`when`<Uri> { Uri.parse(RETURN_URL) }.thenReturn(returnUrl)
            mockConstruction(Intent::class.java) { _, context ->
                constructorArguments.addAll(context.arguments())
            }.use {
                val result = RedirectRouter.resolveReturnIntent(intent)

                assertSame(it.constructed().single(), result)
            }
        }

        assertEquals(listOf<Any?>(Intent.ACTION_VIEW, returnUrl), constructorArguments)
    }

    @Test
    fun `other intents are passed on unchanged`() {
        val intent = mock(Intent::class.java)

        assertSame(intent, RedirectRouter.resolveReturnIntent(intent))
    }

    private companion object {
        const val RETURN_URL = "adyencheckout://com.example.app/adyenPayment?redirectResult=token"
    }
}
