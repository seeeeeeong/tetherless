package io.github.seeeeeeong.tetherless.app.proxy

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

sealed interface ProxyState {
    data object Stopped : ProxyState

    data class Running(val port: Int, val cellular: Boolean) : ProxyState

    data class Failed(val reason: String) : ProxyState
}

object ProxyStateStore {
    private val mutableState = MutableStateFlow<ProxyState>(ProxyState.Stopped)

    val state: StateFlow<ProxyState> = mutableState.asStateFlow()

    internal fun update(state: ProxyState) {
        mutableState.value = state
    }

    internal fun markCellular(bound: Boolean) {
        mutableState.update { state -> if (state is ProxyState.Running) state.copy(cellular = bound) else state }
    }
}
