package io.github.seeeeeeong.tetherless.socks.server

internal class BoundedCache<K, V>(private val capacity: Int) {
    private val entries =
        object : LinkedHashMap<K, V>(capacity, LOAD_FACTOR, true) {
            override fun removeEldestEntry(eldest: MutableMap.MutableEntry<K, V>?): Boolean = size > capacity
        }

    fun getOrPut(key: K, compute: () -> V): V = entries.getOrPut(key, compute)

    private companion object {
        const val LOAD_FACTOR = 0.75f
    }
}
