# The D13 transform of metadatastician/kyq a33f2fe verification/proofs/rocq/KyqSpine.v
# into verification/proofs/coq/CodecSpine.v. Line addresses, so it holds for
# that revision only. Lines 10-11 (the header's list of the theorems that stay
# in kyq) are replaced in place; lines 445-505 (translation validation and
# one_arg_not_tv) and 507-522 (the file's own Print Assumptions) are dropped.
10s|.*|     (tv_sound, tv_complete, tv_iff and one_arg_not_tv stay in|
11s|.*|      metadatastician/kyq: translation validation, not this file)|
445,505d
507,522d
