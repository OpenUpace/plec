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

open Ast

let lookup symMap (x : id) =
  try Hashtbl.find symMap x
  with Not_found ->
    let error_info = "Unbound variable '" ^ x ^ "'" in
    failwith error_info

let extend symMap (x : id) (info : typ) =
  if Hashtbl.mem symMap x then begin
    let error_info = "Redefinition of '" ^ x ^ "'" in
    failwith error_info
  end
  else Hashtbl.replace symMap x info

let typ_mismatch t1 t2 =
  let error_info =
    "This expression has type " ^ t1
    ^ " but an expression was expected of type " ^ t2
  in
  failwith error_info

let rec typeof symMap = function
  | Lit l -> typeof_lit symMap l
  | Var x -> lookup symMap x
  | BinOp (op, e1, e2) -> typeof_binop symMap op e1 e2
  | Assign (x, e) -> typeof_assign symMap x e

and typeof_lit symMap lit =
  match lit with IntLit _ -> TInt | BoolLit _ -> TBool | UnitLit _ -> TUnit

(*
 * HACK: Because we are not implemented the type inference; thus, the type of result is empty in error information.
 *)
and typeof_binop symMap op e1 e2 =
  match op with
  | Add | Sub | Mul ->
      let t1, t2 = (typeof symMap e1, typeof symMap e2) in
      if t1 = TInt && t2 = TInt then TInt
      else
        typ_mismatch
          (string_of_type t1 ^ " -> " ^ string_of_type t2 ^ " -> ?")
          (string_of_type TInt)
  | Gt | Lt ->
      let t1, t2 = (typeof symMap e1, typeof symMap e2) in
      if t1 = t2 then TBool else failwith "Type mismatch."

and typeof_assign symMap x e =
  let t1 = typeof symMap e in
  extend symMap x t1;
  TUnit

let rec type_check_stmt symMap (s : stmt) =
  match s with
  | Pass -> ()
  | If (e, s1, s2) ->
      let e_t = typeof symMap e in
      if e_t != TBool then
        typ_mismatch (string_of_type e_t) (string_of_type TBool)
      else begin
        type_check_stmt symMap s1;
        type_check_stmt symMap s2;
        ()
      end
  | While (e, s) ->
      let e_t = typeof symMap e in
      if e_t != TBool then
        typ_mismatch (string_of_type e_t) (string_of_type TBool)
      else begin
        type_check_stmt symMap s;
        ()
      end
  | VarDecl (t, x, e) ->
      extend symMap x t;
      let e_t = typeof symMap e in
      if e_t != t then typ_mismatch (string_of_type e_t) (string_of_type t)
      else ()
  | Block stmt_lst -> List.iter (fun x -> type_check_stmt symMap x) stmt_lst
