package com.adyen.checkout.flutter.components

/**
 * Keeps track of the submit actions of native components by their Flutter platform view id,
 * so that Flutter can trigger a submit for a specific component (e.g. a Flutter-side pay button).
 */
internal class ComponentSubmitRegistry {
    private val submitActions = mutableMapOf<Long, () -> Unit>()

    fun register(
        viewId: Long,
        submit: () -> Unit
    ) {
        submitActions[viewId] = submit
    }

    fun unregister(viewId: Long) {
        submitActions.remove(viewId)
    }

    /**
     * @return true if a submit action was registered for [viewId] and has been invoked, false otherwise.
     */
    fun submit(viewId: Long): Boolean {
        val submitAction = submitActions[viewId] ?: return false
        submitAction()
        return true
    }
}
