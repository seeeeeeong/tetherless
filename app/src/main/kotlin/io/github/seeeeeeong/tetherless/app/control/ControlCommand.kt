package io.github.seeeeeeong.tetherless.app.control

enum class ControlCommand(val word: String) {
    STATUS("status"),
    ID("id"),
    STOP("stop"),
    ;

    companion object {
        fun parse(line: String?): ControlCommand? = entries.firstOrNull { it.word == line?.trim()?.lowercase() }
    }
}

interface ControlHandler {
    fun status(): String

    fun id(): String

    fun stop()
}
