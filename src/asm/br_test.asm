        .sect   ".text"
        .global br_test
br_test:
        B       .S2     target
        NOP     5
target:
        NOP
