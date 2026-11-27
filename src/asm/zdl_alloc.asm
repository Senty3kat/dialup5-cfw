; DialUp CFW: Снятие лимита размера ZDL (Shared RAM fallback allocator)
; При нехватке штатного слота 30 КБ выделяет память из Shared RAM 0x80001000..0x8001FFFF (124 КБ)

ALLOC_ORIG      .set    0xC00D3C0C
TOP_PTR         .set    0x80000200
SHR_BASE        .set    0x80001000

        .text
        .global zdl_alloc
zdl_alloc:
        STW     .D2T2   B3,*B15--(16)
        STW     .D2T1   A4,*+B15(4)
        STW     .D2T2   B4,*+B15(8)
        STW     .D2T1   A6,*+B15(12)

        ; 1. Пробуем штатный аллокатор Zoom OS
        MVKL    .S2     ALLOC_ORIG,B1
        MVKH    .S2     ALLOC_ORIG,B1
        B       .S2     B1
        ADDKPC  .S2     orig_ret,B3,4
orig_ret:
        ; Если вернул не 0, выходим (хватило штатного пула)
        MV      .L1     A4,A1
        NOP     4
  [A1]  B       .S1     done
        NOP     5

        ; 2. Не хватило места: выделяем из Shared RAM
        LDW     .D2T1   *+B15(4),A1     ; A1 = запрошенный размер
        NOP     4

        MVKL    .S1     TOP_PTR,A0
        MVKH    .S1     TOP_PTR,A0
        LDW     .D1T1   *A0,A2          ; A2 = текущий указатель
        NOP     4

        ; Если еще не инициализирован (0), ставим SHR_BASE
  [!A2] MVKL    .S1     SHR_BASE,A2
  [!A2] MVKH    .S1     SHR_BASE,A2

        MV      .L1     A2,A4           ; A4 = возвращаемый адрес

        ; Выравниваем размер на 8 байт
        ADD     .L1     7,A1,A1
        CLR     .S1     A1,0,2,A1
        ADD     .L1     A1,A2,A3        ; A3 = новый top_ptr
        STW     .D1T1   A3,*A0

done:
        LDW     .D2T2   *++B15(16),B3
        NOP     4
        B       .S2     B3
        NOP     5
