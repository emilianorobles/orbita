/// Lógica pura del dominio: timeline del ayuno, día de crédito, puntos,
/// peso de tendencia y déficit (PLAN §1, §3 a §5).
///
/// Regla: este módulo solo importa Foundation. Nunca llama a `Date()`;
/// el "ahora", el calendario y la zona horaria se inyectan.
public enum OrbitaCore {
    /// Nombre del módulo; lo usa la prueba de humo.
    public static let moduleName = "OrbitaCore"
}
