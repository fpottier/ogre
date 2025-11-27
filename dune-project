(lang dune 3.11)
(name ogre)
(generate_opam_files true)
(package
  (name ogre)
  (authors
    "François Pottier <francois.pottier@inria.fr>"
  )
  (maintainers
    "François Pottier <francois.pottier@inria.fr>"
  )
  (source (uri git+https://github.com/fpottier/ogre.git))
  (homepage https://github.com/fpottier/ogre/)
  (bug_reports https://github.com/fpottier/ogre/issues)
  (synopsis "A congruence closure algorithm")
  (license "LGPL-2.0-only WITH OCaml-LGPL-linking-exception")
  (depends
    ocaml
    (dune (>= 3.11))
    hector
    hachis
  )
)
