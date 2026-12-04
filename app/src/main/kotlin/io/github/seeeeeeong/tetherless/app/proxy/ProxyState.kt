package io.github.seeeeeeong.tetherless.app.proxy

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

sealed interface ProxyState {
    data object Stopped : ProxyState

    data class Running(val port: Int) : ProxyState

    data class Failed(val reason: String) : ProxyState
}

object ProxyStateStore {
    private val mutableState = MutableStateFlow<ProxyState>(ProxyState.Stopped)

    val state: StateFlow<ProxyState> = mutableState.asStateFlow()

    internal fun update(state: ProxyState) {
        mutableState.value = state
    }
}
