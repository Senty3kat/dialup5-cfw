; Minimal trampoline for expr_bridge located in the uncached C10 alias.
; expr_bridge saves and restores B3 itself, so this wrapper must not touch B3.

TARGET          .set    0xC10F1900

        .sect   ".text"
        .global expr_c10_wrapper
        .align  32

expr_c10_wrapper:
        MVKL    .S2     TARGET,B5
        MVKH    .S2     TARGET,B5
        B       .S2     B5
        NOP     5
