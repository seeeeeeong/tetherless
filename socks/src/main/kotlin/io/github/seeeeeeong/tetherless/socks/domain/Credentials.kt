package io.github.seeeeeeong.tetherless.socks.domain

import java.security.MessageDigest

class Credentials(val username: String, private val password: String) {
    fun accepts(candidate: Credentials): Boolean = MessageDigest.isEqual(fingerprint(), candidate.fingerprint())

    private fun fingerprint(): ByteArray = "$username\u0000$password".toByteArray(Charsets.UTF_8)

    override fun toString(): String = "Credentials(username=$username)"
}
