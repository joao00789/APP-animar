package com.atelie.studio.core.model

import java.util.UUID

fun newId(prefix: String): String = "${prefix}_${UUID.randomUUID().toString().take(8)}"
