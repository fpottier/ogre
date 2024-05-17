(* This module implements integer vectors. *)

(* It is important to let the compiler see that the type of elements of [int].
   This allows the compiler to eliminate the write barrier (that is, a call to
   [caml_modify]) when an array slot is written. This improves performance and
   makes it potentially OK to use an unscanned/uninitialized array factory.

   Thus, this code should NOT be shared with a more general [Vector] module
   that works with an arbitrary type of elements. It could be made a functor
   that expects an arbitrary type of elements, provided this type is marked
   [@@immediate]. *)

(* -------------------------------------------------------------------------- *)

module A = struct

  include Array

  (* [create capacity] allocates a new data array whose capacity is
     [capacity]. We do not assume that the array is initialized. *)

  (* At the moment, a safe array factory is used. *)

  include
    ArrayFactory.Default (struct
      type element = int
      let default = 0
    end)

  (* We do not create arrays using [Array.init], because we wish to
     consistently use the factory function [create]. *)

  let init n f : int array =
    assert (0 <= n);
    let a = create n in
    for i = 0 to n - 1 do
      a.(i) <- f i
    done;
    a

  (* We do not create arrays using [Array.sub], because we wish to
     consistently use the factory function [create]. *)

  let prefix a n : int array =
    assert (0 <= n && n <= length a);
    let dst = create n in
    for i = 0 to n - 1 do
      dst.(i) <- a.(i)
    done;
    dst

  (* We do not initialize arrays using [Array.fill] or [Array.blit], because
     applying these polymorphic functions to an uninitialized array could be
     dangerous. (The GC's write barrier, [caml_modify], reads and examines the
     value that is overwritten.) We perform ordinary assignments [a.(i) <- v],
     which, at type [int], are safe: when the element type is known to be
     [int], the OCaml compiler does not emit a call to [caml_modify]. *)

end

(* -------------------------------------------------------------------------- *)

type vector = {
  (* The logical length of the vector. *)
  mutable length   : int;
  (* The physical capacity of the vector.
     This is the same as the length of the [data] array. *)
  mutable capacity : int;
  (* The data array. *)
  mutable data     : int array;
}

type element = int
type length = int
type capacity = int
type index = int

let[@inline] length v =
  v.length

let[@inline] is_empty v =
  length v = 0

let[@inline] capacity v =
  assert (v.length <= v.capacity);
  assert (v.capacity = A.length v.data);
  v.capacity

let make capacity =
  let length = 0 in
  let data = A.create capacity in
  { length; capacity; data }

let[@inline] create () =
  make 0

let init n f =
  let length = n
  and capacity = n
  and data = A.init n f in
  { length; capacity; data }

let copy v =
  (* The length of the original vector is the capacity of the new vector. *)
  let { length; data; _ } = v in
  let capacity = length in
  let data = A.prefix data length in
  { length; capacity; data }

let elements v =
  let { length; data; _ } = v in
  A.prefix data length

let[@inline] validate v i =
   assert (0 <= i && i < v.length)

let[@inline] get v i =
  validate v i;
  A.get v.data i

let[@inline] set v i x =
  validate v i;
  A.set v.data i x

let pop v =
  let { length; _ } = v in
  assert (length > 0);
  let i = length - 1 in
  v.length <- i;
  A.get v.data i

let pop_opt v =
  let { length; _ } = v in
  if length > 0 then
    let i = length - 1 in
    v.length <- i;
    Some (A.get v.data i)
  else
    None

let drop v =
  let { length; _ } = v in
  assert (length > 0);
  let i = length - 1 in
  v.length <- i

let truncate v n =
  assert (0 <= n);
  if n < length v then
    v.length <- n

let[@inline] clear v =
  v.length <- 0

let reset v =
  v.length <- 0;
  let capacity = 0 in
  v.capacity <- capacity;
  v.data <- A.create capacity

let set_lower_capacity v new_capacity =
  assert (new_capacity < v.capacity);
  v.length <- min v.length new_capacity;
  v.capacity <- new_capacity;
  v.data <- A.prefix v.data new_capacity

let set_higher_capacity v new_capacity =
  let { capacity; length; data } = v in
  assert (new_capacity > capacity);
  let new_data = A.create new_capacity in
  (* Do not use [Array.blit]. *)
  for i = 0 to length - 1 do
    new_data.(i) <- data.(i)
  done;
  v.capacity <- new_capacity;
  v.data <- new_data

let set_capacity v new_capacity =
  assert (0 <= new_capacity);
  if new_capacity < capacity v then
    set_lower_capacity v new_capacity
  else if new_capacity > capacity v then
    set_higher_capacity v new_capacity

(* We jump to size at least 8 in all situations; we grow by a factor of 2
   under a certain threshold, and by a factor of 3/2 beyond this threshold. *)

let[@inline] next_capacity capacity =
  max 8 (
    if capacity <= 512 then capacity * 2
    else capacity + capacity / 2
  )

let ensure_higher_capacity v request =
  let { capacity; _ } = v in
  assert (request > capacity);
  let new_capacity = max (next_capacity capacity) request in
  assert (new_capacity > capacity);
  set_higher_capacity v new_capacity

let[@inline] ensure_capacity v request =
  assert (0 <= request);
  if request > capacity v then
    ensure_higher_capacity v request

let[@inline] ensure_extra_capacity v delta =
  assert (0 <= delta);
  ensure_capacity v (length v + delta)

let fit_capacity v =
  let { length; capacity; data } = v in
  if length < capacity then begin
    v.capacity <- length;
    v.data <- A.prefix data length
  end

let push v x =
  let { length; capacity; data } = v in
  if length < capacity then begin
    A.set data length x;
    v.length <- length + 1
  end
  else begin
    assert (length = capacity);
    ensure_higher_capacity v (length + 1);
    (* Try again. *)
    let { length; capacity; data } = v in
    assert (length < capacity);
    A.set data length x;
    v.length <- length + 1
  end

let[@inline] iter f v =
  let { length; data; _ } = v in
  for i = 0 to length - 1 do
    f (A.get data i)
  done

let find f v =
  let { length; data; _ } = v in
  let rec find i =
    if i = length then
      raise Not_found
    else if f (A.get data i) then
      i
    else
      find (i + 1)
  in
  find 0

let show show v =
  "[|" ^
  Show.separated iter show "; " v ^
  "|]"
