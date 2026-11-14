%{
  open Ast
%}

%token <int> INT
%token <string> ID
%token EOF
%token PLUS MINUS TIMES GT LT
%token ASSIGN
%token PASS
%token TRUE FALSE
%token IF THEN ELSE
%token WHILE DO
%token LET BEGIN END
%token LPAREN RPAREN SEMICOLON COLON
%token TINT TBOOL TUNIT

%right ASSIGN
%nonassoc GT LT
%left PLUS MINUS
%left TIMES

%start <Ast.prog> prog

%%
prog:
  | s = stmt EOF { s }

stmt:
  | PASS { Pass }
  | IF e = expr THEN s1 = stmt ELSE s2 = stmt { If (e, s1, s2) }
  | IF e = expr THEN s = stmt { If (e, s, Pass) }
  | WHILE e = expr DO s = stmt { While (e, s) }
  | LET x = ID COLON t = typ ASSIGN e = expr SEMICOLON { VarDecl (t, x, e)}
  | BEGIN lst = list(stmt) END { Block (lst) }

expr:
  | LPAREN e = expr RPAREN { e }
  | lit = literal { Lit lit }
  | id = ID { Var id }
  | e1 = expr PLUS e2 = expr { BinOp (Add, e1, e2) }
  | e1 = expr MINUS e2 = expr { BinOp (Sub, e1, e2) }
  | e1 = expr TIMES e2 = expr { BinOp (Mul, e1, e2) }
  | e1 = expr GT e2 = expr { BinOp (Gt, e1, e2) }
  | e1 = expr LT e2 = expr { BinOp (Lt, e1, e2) }
  | id = ID ASSIGN e = expr { Assign (id, e) }

typ:
  | TINT { TInt }
  | TBOOL { TBool }
  | TUNIT { TUnit }

literal:
  | n = INT { IntLit n }
  | TRUE { BoolLit true }
  | FALSE { BoolLit false }
  | LPAREN RPAREN { UnitLit () }
