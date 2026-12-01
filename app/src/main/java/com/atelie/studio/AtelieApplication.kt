package com.atelie.studio

import android.app.Application
import com.atelie.studio.core.storage.PaletteStore
import com.atelie.studio.core.storage.ProjectRepository
import java.io.File

/** Pontos de acesso centrais. Substituído por injeção de dependências nas fases seguintes. */
class AtelieApplication : Application() {

    lateinit var projects: ProjectRepository
        private set
    lateinit var palettes: PaletteStore
        private set

    override fun onCreate() {
        super.onCreate()
        val root = File(filesDir, "atelie")
        projects = ProjectRepository(root)
        palettes = PaletteStore(File(root, "colors"))
    }

    companion object {
        fun from(context: android.content.Context): AtelieApplication =
            context.applicationContext as AtelieApplication
    }
}
