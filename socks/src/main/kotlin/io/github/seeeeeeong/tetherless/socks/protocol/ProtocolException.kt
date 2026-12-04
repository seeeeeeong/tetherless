package io.github.seeeeeeong.tetherless.socks.protocol

import java.io.IOException

class ProtocolException(val reply: ReplyCode) : IOException("SOCKS5 request rejected with $reply")
