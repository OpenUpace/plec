(*
   Copyright 2026 Ai-Upace

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
*)

let digit = [%sedlex.regexp? '0' .. '9']
let binary_d = [%sedlex.regexp? '0' .. '1']
let ternary_d = [%sedlex.regexp? 'N' | '0' | '1'] (* The future feature *)
let hex_d = [%sedlex.regexp? 'a' .. 'f' | 'A' .. 'F']
let hex_digit = [%sedlex.regexp? digit | hex_d]
let alpha = [%sedlex.regexp? 'a' .. 'z' | 'A' .. 'Z']
let id = [%sedlex.regexp? alpha | Star (alpha | digit | '_')]

let rec token buf =
  match%sedlex buf with
  | Plus digit -> Parser.INT (int_of_string (Sedlexing.Utf8.lexeme buf))
  | "0b", Plus binary_d | "0x", Plus hex_digit ->
      Parser.INT (int_of_string (Sedlexing.Utf8.lexeme buf))
  | "if" -> Parser.IF
  | "then" -> Parser.THEN
  | "else" -> Parser.ELSE
  | "while" -> Parser.WHILE
  | "do" -> Parser.DO
  | "let" -> Parser.LET
  | "begin" -> Parser.BEGIN
  | "end" -> Parser.END
  | '=' -> Parser.ASSIGN
  | "pass" -> Parser.PASS
  | "true" -> Parser.TRUE
  | "false" -> Parser.FALSE
  | "int" -> Parser.TINT
  | "bool" -> Parser.TBOOL
  | "return" -> Parser.RETURN
  | "fn" -> Parser.FN
  | '(' -> Parser.LPAREN
  | ')' -> Parser.RPAREN
  | '+' -> Parser.PLUS
  | '-' -> Parser.MINUS
  | '*' -> Parser.TIMES
  | '>' -> Parser.GT
  | '<' -> Parser.LT
  | ';' -> Parser.SEMICOLON
  | ':' -> Parser.COLON
  | ',' -> Parser.COMMA
  | '\n' ->
      Sedlexing.new_line buf;
      token buf
  | Plus white_space -> token buf
  | id -> Parser.ID (Sedlexing.Utf8.lexeme buf)
  | eof -> Parser.EOF
  | _ -> failwith ("Unexpected character: " ^ Sedlexing.Utf8.lexeme buf)

(* Approach 1: classic API — wrap into [Lexing.lexbuf -> token] *)
let tokenize buf =
  let lexing_lexbuf = Lexing.from_string "" in
  let tokenize _lexing_lexbuf =
    let tok = token buf in
    let start_pos, end_pos = Sedlexing.lexing_positions buf in
    _lexing_lexbuf.Lexing.lex_start_p <- start_pos;
    _lexing_lexbuf.Lexing.lex_curr_p <- end_pos;
    tok
  in
  (tokenize, lexing_lexbuf)

(* Approach 2: incremental API — use [Sedlexing.with_tokenizer] *)
let tokenize_incremental buf = Sedlexing.with_tokenizer token buf
