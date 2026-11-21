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

type symbol_info = { sym_type : typ; is_mutable : bool }
type scope = (string, symbol_info) Hashtbl.t
type symbol_tbl = { mutable scopes : scope list }

let create () = { scopes = [ Hashtbl.create 0 ] }

let enter_scope (symtbl : symbol_tbl) =
  symtbl.scopes <- Hashtbl.create 0 :: symtbl.scopes

let exit_scope (symtbl : symbol_tbl) =
  match symtbl.scopes with
  | [] -> failwith "The scope stack is empty."
  | [ _ ] -> failwith "Cannot exit the global scope."
  | _ :: rest -> symtbl.scopes <- rest

let lookup symtbl (x : id) =
  let rec search = function
    | [] -> { sym_type = TUnit; is_mutable = false }
    | scope :: rest -> (
        try Hashtbl.find scope x
        with Not_found ->
          let error_info = "Unbound variable '" ^ x ^ "'" in
          failwith error_info)
  in
  search symtbl.scopes

let rec extend symtbl (x : id) (info : symbol_info) =
  match symtbl.scopes with
  | [] -> failwith "The scope stack is empty."
  | top :: rest ->
      if Hashtbl.mem top x then
        let error_info = "Redefinition of '" ^ x ^ "'" in
        failwith error_info
      else (
        Hashtbl.replace top x info;
        symtbl.scopes <- top :: rest)

(* Check whether x is defined in current scope. *)
let is_defined symtbl x : bool =
  match symtbl.scopes with [] -> false | top :: _ -> Hashtbl.mem top x

let typ_mismatch t1 t2 =
  let error_info =
    "This expression has type " ^ t1
    ^ " but an expression was expected of type " ^ t2
  in
  failwith error_info

let rec typeof symtbl = function
  | Lit l -> typeof_lit symtbl l
  | Var x -> lookup symtbl x
  | BinOp (op, e1, e2) -> typeof_binop symtbl op e1 e2
  | _ -> { sym_type = TUnit; is_mutable = false }

and typeof_lit symtbl lit =
  match lit with
  | IntLit _ -> { sym_type = TInt; is_mutable = false }
  | BoolLit _ -> { sym_type = TBool; is_mutable = false }
  | UnitLit _ -> { sym_type = TUnit; is_mutable = false }

(*
 * HACK: Because we are not implemented the type inference; thus, the type of result is empty in error information.
 *)
and typeof_binop symtbl op e1 e2 =
  match op with
  | Add | Sub | Mul ->
      let info1, info2 = (typeof symtbl e1, typeof symtbl e2) in
      if info1.sym_type = TInt && info2.sym_type = TInt then
        { sym_type = TInt; is_mutable = false }
      else
        typ_mismatch
          (string_of_type info1.sym_type
          ^ " -> "
          ^ string_of_type info2.sym_type
          ^ " -> ?")
          (string_of_type TInt)
  | Gt | Lt ->
      let info1, info2 = (typeof symtbl e1, typeof symtbl e2) in
      if info1.sym_type = info2.sym_type then
        { sym_type = TBool; is_mutable = false }
      else failwith "Type mismatch."

let rec type_check_stmt symtbl (s : stmt) =
  match s with
  | Pass -> ()
  | Assign (x, e) ->
      let x_info = lookup symtbl x in
      let t1 = typeof symtbl e in
      if x_info.is_mutable = true then
        if x_info.sym_type = t1.sym_type then ()
        else
          typ_mismatch
            (string_of_type x_info.sym_type)
            (string_of_type t1.sym_type)
      else failwith ("Variable '" ^ x ^ "'is immutable.")
  | If (e, s1, s2) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then
        typ_mismatch (string_of_type e_info.sym_type) (string_of_type TBool)
      else begin
        type_check_stmt symtbl s1;
        type_check_stmt symtbl s2;
        ()
      end
  | While (e, s) ->
      let e_info = typeof symtbl e in
      if e_info.sym_type != TBool then
        typ_mismatch (string_of_type e_info.sym_type) (string_of_type TBool)
      else begin
        type_check_stmt symtbl s;
        ()
      end
  | VarDecl (t, x, e) ->
      extend symtbl x { sym_type = t; is_mutable = true };
      let e_info = typeof symtbl e in
      if e_info.sym_type != t then
        typ_mismatch (string_of_type e_info.sym_type) (string_of_type t)
      else ()
  | Block stmt_lst ->
      (* A statement block creates a new scope; 
         thus, that enables varible shadowing *)
      enter_scope symtbl;
      List.iter (fun x -> type_check_stmt symtbl x) stmt_lst;
      exit_scope symtbl
  | _ -> ()
