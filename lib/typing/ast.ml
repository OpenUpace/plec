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

type id = string
type literal = IntLit of int | BoolLit of bool | UnitLit of unit
type binop = Add | Sub | Mul | Gt | Lt
type typ = TInt | TBool | TUnit

type expr =
  | Lit of literal
  | Var of id
  | BinOp of binop * expr * expr
  | Assign of id * expr (* x = e *)

type stmt =
  | Pass
  | If of expr * stmt * stmt
  | While of expr * stmt
  | VarDecl of typ * id * expr (* let var: ty = e *)
  | Block of stmt list

type prog = stmt

(* Printer *)
let string_of_literal = function
  | IntLit n -> string_of_int n
  | BoolLit b -> string_of_bool b
  | UnitLit u -> "()"

let string_of_type = function
  | TInt -> "int"
  | TBool -> "bool"
  | TUnit -> "unit"

let string_of_binop = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Gt -> ">"
  | Lt -> "<"

let rec string_of_expr = function
  | Lit lit -> string_of_literal lit
  | Var id -> id
  | BinOp (op, e1, e2) ->
      string_of_expr e1 ^ " " ^ string_of_binop op ^ " " ^ string_of_expr e2
  | Assign (id, e) -> id ^ " = " ^ string_of_expr e

let rec string_of_stmt = function
  | Pass -> " pass "
  | If (e, s1, s2) ->
      " if " ^ string_of_expr e ^ " then " ^ string_of_stmt s1 ^ "else "
      ^ string_of_stmt s2
  | While (e, s) -> " while " ^ string_of_expr e ^ " do " ^ string_of_stmt s
  | VarDecl (t, v, e) ->
      " let " ^ v ^ " : " ^ string_of_type t ^ " = " ^ string_of_expr e
  | Block ls -> " begin " ^ string_of_stmt_list ls ^ " end "

and string_of_stmt_list lst =
  let elements = List.map string_of_stmt lst in
  "[" ^ String.concat "; " elements ^ "]"
