; Minimal trampoline for smart_ui_fps in the uncached C10 alias.
; The C10 body saves B3 itself and returns to the original CALLP return
; address, so this wrapper must not touch B3 or allocate a stack frame.

TARGET          .set    0xC10F4800

        .sect   ".text"
        .global fps_c10_wrapper
        .align  32

fps_c10_wrapper:
        MVKL    .S2     TARGET,B5
        MVKH    .S2     TARGET,B5
        B       .S2     B5
        NOP     5
