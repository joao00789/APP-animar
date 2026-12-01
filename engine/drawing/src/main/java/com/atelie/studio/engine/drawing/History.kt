package com.atelie.studio.engine.drawing

/** Ação reversível. [redo] também executa a ação pela primeira vez. */
interface UndoableAction {
    val label: String
    fun undo()
    fun redo()
}

/** Histórico de operações com pilha limitada (evita consumo excessivo de memória). */
class History(private val limit: Int = 100) {

    private val undoStack = ArrayDeque<UndoableAction>()
    private val redoStack = ArrayDeque<UndoableAction>()

    val canUndo: Boolean get() = undoStack.isNotEmpty()
    val canRedo: Boolean get() = redoStack.isNotEmpty()
    val undoLabel: String? get() = undoStack.lastOrNull()?.label
    val redoLabel: String? get() = redoStack.lastOrNull()?.label

    fun execute(action: UndoableAction) {
        action.redo()
        pushExecuted(action)
    }

    /** Armazena uma ação que já foi executada pelo chamador. */
    fun pushExecuted(action: UndoableAction) {
        undoStack.addLast(action)
        redoStack.clear()
        while (undoStack.size > limit) undoStack.removeFirst()
    }

    fun undo(): Boolean {
        val action = undoStack.removeLastOrNull() ?: return false
        action.undo()
        redoStack.addLast(action)
        return true
    }

    fun redo(): Boolean {
        val action = redoStack.removeLastOrNull() ?: return false
        action.redo()
        undoStack.addLast(action)
        return true
    }

    fun clear() {
        undoStack.clear()
        redoStack.clear()
    }

    /** Cria uma ação genérica a partir de lambdas. */
    class LambdaAction(
        override val label: String,
        private val undoBlock: () -> Unit,
        private val redoBlock: () -> Unit,
    ) : UndoableAction {
        override fun undo() = undoBlock()
        override fun redo() = redoBlock()
    }
}
