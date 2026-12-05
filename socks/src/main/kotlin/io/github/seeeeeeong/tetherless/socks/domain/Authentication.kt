package io.github.seeeeeeong.tetherless.socks.domain

sealed interface Authentication {
    data object None : Authentication

    class UsernamePassword(val credentials: Credentials) : Authentication
}
