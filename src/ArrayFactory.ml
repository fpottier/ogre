module type DEFAULT = sig
  type element
  val default : element
end

module type CREATOR = sig
  type element
  val create : int -> element array
end

module Default (D : DEFAULT) = struct
  include D
  let create n = Array.make n default
end

module UnscannedUninitializedInt = struct
  type element = int
  let[@inline] create n =
    (* Allocate an uninitialized memory block, which the GC does not scan. *)
    let a = Obj.new_block Obj.abstract_tag n in
    (* Cast it to the type [element array]. *)
    let a : element array = Obj.obj a in
    (* Do not initialize it! *)
    a
end

module UnscannedInt (D : DEFAULT with type element = int) = struct
  include D
  let create n =
    (* Allocate an uninitialized array, which the GC does not scan. *)
    let a = UnscannedUninitializedInt.create n in
    (* Initialize it. *)
    (* We cannot use [Array.fill], as it can (in some circumstances) read and
       interpret the previous content of the array. Because [a] now has type
       [int array], an ordinary assignment should not have this problem. *)
    for i = 0 to n - 1 do
      a.(i) <- default
    done;
    a
end

(* An alternative way of initializing the array:

external unsafe_fill_bytes : Bytes.t -> offset:int -> len:int -> char -> unit = "caml_fill_bytes"

    (* Fill the array with odd bytes, which are valid integers. *)
    unsafe_fill_bytes (Obj.magic a : Bytes.t)
      ~offset:0
      ~len:(n * (Sys.word_size / 8))
      '\001';

 *)
