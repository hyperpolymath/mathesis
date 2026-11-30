#!/bin/bash
# usage: lockdiff.sh <commit>  -> prints changed packages (name old->new / added / removed)
c=$1
git show $c^:Cargo.lock > /tmp/ld_a 2>/dev/null; git show $c:Cargo.lock > /tmp/ld_b 2>/dev/null
ex(){ awk '/^name = /{n=$3} /^version = /{print n" "$3}' "$1" | tr -d '"' | sort -u; }
ex /tmp/ld_a > /tmp/ld_a2; ex /tmp/ld_b > /tmp/ld_b2
comm -3 /tmp/ld_a2 /tmp/ld_b2 | awk '{print $1}' | sort -u | tr '\n' ' '
