
DEF TEMP-TABLE tt-invheader
      FIELD invid AS INTEGER
      FIELD texto AS CHAR
      INDEX idx1 invid.

DEF TEMP-TABLE tt-invline
    FIELD invid AS INTEGER
    FIELD detalhe AS CHAR
    INDEX idx1 invid.


CREATE tt-invheader.
ASSIGN tt-invheader.invid = 1
       tt-invheader.texto = "A".

CREATE tt-invheader.
ASSIGN tt-invheader.invid = 2
       tt-invheader.texto = "B".

CREATE tt-invheader.
ASSIGN tt-invheader.invid = 3
       tt-invheader.texto = "C".


CREATE tt-invline.
ASSIGN tt-invline.invid = 1
       tt-invline.detalhe = "X".

CREATE tt-invline.
ASSIGN tt-invline.invid = 1
       tt-invline.detalhe = "Y".

CREATE tt-invline.
ASSIGN tt-invline.invid = 2
       tt-invline.detalhe = "Z".

FOR EACH tt-invheader NO-LOCK,
    EACH tt-invline NO-LOCK
    WHERE tt-invline.invid = tt-invheader.invid
    OUTER-JOIN:

    DISP tt-invheader.invid tt-invline.detalhe.
END.

