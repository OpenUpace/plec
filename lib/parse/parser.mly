%{
  open Ast

  let location start_pos end_pos =
  (start_pos.Lexing.pos_lnum,
   start_pos.Lexing.pos_cnum - start_pos.Lexing.pos_bol,
   end_pos.Lexing.pos_lnum,
   end_pos.Lexing.pos_cnum - end_pos.Lexing.pos_bol)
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
%token FN RETURN
%token LPAREN RPAREN SEMICOLON COLON COMMA
%token TINT TBOOL

%nonassoc GT LT
%left PLUS MINUS
%left TIMES
%nonassoc THEN
%nonassoc ELSE

%start <Ast.prog> prog

%%
prog:
  | lst = list(stmt) EOF { lst }
  ;
stmt:
  | PASS { Pass }
  | id = ID ASSIGN e = expr SEMICOLON { Assign (id, e, location $startpos $endpos) }
  | IF e = expr THEN s1 = stmt ELSE s2 = stmt { If (e, s1, s2, location $startpos $endpos) }
  | IF e = expr THEN s = stmt { If (e, s, Pass, location $startpos $endpos) }
  | WHILE e = expr DO s = stmt { While (e, s, location $startpos $endpos) }
  | LET x = ID COLON t = typ ASSIGN e = expr SEMICOLON { VarDecl (t, x, e, location $startpos $endpos)}
  | RETURN e = expr SEMICOLON { Return (e, location $startpos $endpos) }
  | FN name = ID LPAREN args = separated_list(COMMA, arg); RPAREN COLON t = typ BEGIN s = list(stmt) END { FunDecl (name, args, t, Some s) }
  | FN name = ID LPAREN args = separated_list(COMMA, arg); RPAREN COLON t = typ SEMICOLON { FunDecl (name, args, t, None) }
  | BEGIN lst = list(stmt) END { Block (lst) }
  | id = ID LPAREN e = separated_list(COMMA, expr) RPAREN SEMICOLON { Call(id, e, location $startpos $endpos) }
  ;
expr:
  | LPAREN e = expr RPAREN { e }
  | lit = literal { Lit (lit, location $startpos $endpos) }
  | id = ID { Var (id, location $startpos $endpos) }
  | e1 = expr PLUS e2 = expr { BinOp (Add, e1, e2, location $startpos $endpos) }
  | e1 = expr MINUS e2 = expr { BinOp (Sub, e1, e2, location $startpos $endpos) }
  | e1 = expr TIMES e2 = expr { BinOp (Mul, e1, e2, location $startpos $endpos) }
  | e1 = expr GT e2 = expr { BinOp (Gt, e1, e2, location $startpos $endpos) }
  | e1 = expr LT e2 = expr { BinOp (Lt, e1, e2, location $startpos $endpos) }
  | id = ID LPAREN e = separated_list(COMMA, expr) RPAREN { Call(id, e, location $startpos $endpos) }
  ;
typ:
  | TINT { TInt }
  | TBOOL { TBool }
  | LPAREN RPAREN { TUnit }
  ;
literal:
  | n = INT { IntLit n }
  | TRUE { BoolLit true }
  | FALSE { BoolLit false }
  | LPAREN RPAREN { UnitLit () }
  ;
arg:
  k = ID; COLON; v = typ { (k, v) }
  ;