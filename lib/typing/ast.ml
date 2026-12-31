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
type literal = IntLit of int | BoolLit of bool | UnitLit of unit
type binop = Add | Sub | Mul | Gt | Lt
type typ = TInt | TBool | TUnit | TArrow of typ * typ | TUnknown

type location = int * int * int * int
(** start line, column number and end line, column number *)

let rec equal t1 t2 =
  match (t1, t2) with
  | TInt, TInt -> true
  | TBool, TBool -> true
  | TUnit, TUnit -> true
  | TArrow (tl1, tr1), TArrow (tl2, tr2) -> equal tl1 tl2 = equal tr1 tr2
  | _ -> false

type expr =
  | Lit of literal * location
  | Var of string * location
  | BinOp of binop * expr * expr * location
  | Call of string * expr list * location

type stmt =
  | Pass
  | Assign of string * expr * location (* x = e *)
  | If of expr * stmt * stmt * location
  | While of expr * stmt * location
  | VarDecl of typ * string * expr * location (* let var: ty = e *)
  | Block of stmt list
  | Return of expr * location
  | FunDecl of
      string
      * (string * typ) list
      * typ
      * stmt list option (* fn function_name(a: typ, ...) : typ [stmt] option *)
  | Call of string * expr list * location

type prog = stmt list

(* Printer *)
let rec string_of_type = function
  | TInt -> "int"
  | TBool -> "bool"
  | TUnit -> "unit"
  | TArrow (t1, t2) -> string_of_type t1 ^ " -> " ^ string_of_type t2
  | TUnknown -> "?"

let string_of_binop = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Gt -> ">"
  | Lt -> "<"

let string_of_list f lst =
  let elements = List.map f lst in
  "[" ^ String.concat "; " elements ^ "]"

let string_of_list_option (list : 'a list option) (f : 'a list -> string) =
  match list with None -> " none " | Some lst -> f lst

let rec string_of_expr = function
  | Lit (lit, loc) -> string_of_location loc ^ string_of_literal lit
  | Var (sym, loc) -> string_of_location loc ^ sym
  | BinOp (op, e1, e2, loc) ->
      string_of_location loc ^ string_of_expr e1 ^ " " ^ string_of_binop op
      ^ " " ^ string_of_expr e2
  | Call (callee, params, loc) ->
      string_of_location loc ^ callee ^ string_of_list string_of_expr params

and string_of_literal = function
  | IntLit n -> string_of_int n
  | BoolLit b -> string_of_bool b
  | UnitLit u -> "()"

and string_of_location = function
  | start_line, start_col, end_line, end_col ->
      if start_line = end_line then
        "lines " ^ string_of_int start_line ^ ", characters "
        ^ string_of_int start_col ^ "-" ^ string_of_int end_col ^ " : "
      else
        "lines " ^ string_of_int start_line ^ " - " ^ string_of_int end_line
        ^ " , characters " ^ string_of_int start_col ^ " - "
        ^ string_of_int end_col ^ " : "

let rec string_of_stmt = function
  | Pass -> " pass "
  | Assign (sym, e, loc) ->
      string_of_location loc ^ sym ^ " = " ^ string_of_expr e
  | If (e, s1, s2, loc) ->
      string_of_location loc ^ " if " ^ string_of_expr e ^ " then "
      ^ string_of_stmt s1 ^ " else " ^ string_of_stmt s2
  | While (e, s, loc) ->
      string_of_location loc ^ " while " ^ string_of_expr e ^ " do "
      ^ string_of_stmt s
  | VarDecl (t, v, e, loc) ->
      string_of_location loc ^ " let " ^ v ^ " : " ^ string_of_type t ^ " = "
      ^ string_of_expr e
  | Block xs -> " begin " ^ string_of_list string_of_stmt xs ^ " end "
  | Return (e, loc) -> string_of_location loc ^ " return " ^ string_of_expr e
  | FunDecl (sym, params, rt, s) ->
      " fn " ^ sym ^ " ("
      ^ string_of_list string_of_tuple params
      ^ ") : " ^ string_of_type rt
      ^ string_of_list_option s (string_of_list string_of_stmt)
  | Call (callee, params, loc) ->
      string_of_location loc ^ callee ^ string_of_list string_of_expr params

and string_of_tuple (tuple : string * typ) =
  match tuple with sym, t -> sym ^ " : " ^ string_of_type t

let f_fst (a, _, _, _) = a
let f_snd (_, b, _, _) = b
let trd (_, _, c, _) = c
let fth (_, _, _, d) = d
