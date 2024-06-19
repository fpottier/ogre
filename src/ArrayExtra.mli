(**[filter_map f xs] applies [f] to every element [x] of the array [xs],
   filters out [None] results, and returns an array of the remaining
   results. *)
val filter_map : ('a -> 'b option) -> 'a array -> 'b array

(**[filter_mapi f xs] applies [f] to every index-element pair [(i, xs)] of
   the array [xs], filters out [None] results, and returns an array of the
   remaining results. *)
val filter_mapi : (int -> 'a -> 'b option) -> 'a array -> 'b array

(**[transform f a] applies the transformation [f] to every element of the
   array [a], in turn, from left to right. The array is updated in place. *)
val transform : ('a -> 'a) -> 'a array -> unit

(**[compress equal a] compresses the array [a], in place, so as to remove
   adjacent duplicate elements. It returns the number of unique elements that
   were found; these elements now form an initial segment of the array [a].
   The function [equal] is used to test elements for equality. *)
val compress : ('a -> 'a -> bool) -> 'a array -> int

(**[has_adjacent_duplicates equal a] determines whether the array [a] has two
   adjacent duplicate elements. The function [equal] is used to test elements
   for equality. The array [a] is unaffected. *)
val has_adjacent_duplicates : ('a -> 'a -> bool) -> 'a array -> bool

(**[has_duplicates compare a] determines whether the array [a] has duplicate
   elements (which are not necessarily adjacent). As a side effect, the array
   is sorted. The function [compare] is used to compare elements.  *)
val has_duplicates : ('a -> 'a -> int) -> 'a array -> bool

(**[iter_except_adjacent_duplicates equal f a] applies the function [f] in
   turn to every element of the array [a], except to adjacent duplicate
   elements. That is, if some element is equal to the previous element, then
   it is skipped. In other words, for each maximal run of adjacent equal
   elements, the function [f] is invoked once and only once. The function
   [equal] is used to test elements for equality. The array [a] is
   unaffected. *)
val iter_except_adjacent_duplicates :
  ('a -> 'a -> bool) ->
  ('a -> unit) ->
  'a array -> unit

(**[sort_and_iter_unique compare f a] first sorts the array [a] in place, then
   applies the function [f] once to each unique element. In other words, for
   each maximal group of equal elements, the function [f] is invoked once and
   only once. The function [compare] is used to compare elements for
   equality. *)
val sort_and_iter_unique :
  ('a -> 'a -> int) ->
  ('a -> unit) ->
  'a array -> unit

type run =
  int * int

(**[foreach_increasing_run compare yield accu a] iterates over the consecutive
   increasing runs of elements of the array [a]. The total ordering function
   [compare] is used to identify increasing runs. Each run is described as a
   semi-open interval [(i, j)] of indices into the array [a]. Each run is
   passed in turn to the function [yield]. An accumulator, whose initial value
   is [accu], is threaded through the sequence of calls to [yield]. *)
val foreach_increasing_run :
  ('a -> 'a -> int) ->
  ('b -> run -> 'b) ->
  'b -> 'a array -> 'b

(**[increasing_run compare a] returns a list of the consecutive increasing
   runs of elements of the array [a]. The total ordering function [compare] is
   used to identify increasing runs. Each run is described as a semi-open
   interval [(i, j)] of indices into the array [a]. *)
val increasing_runs :
  ('a -> 'a -> int) ->
  'a array -> run list
