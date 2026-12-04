package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint

data class Request(val command: Command, val endpoint: Endpoint)
