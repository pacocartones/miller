go build github.com/johnkerl/miller/v6/cmd/mlr
export PATH="$PWD:$PATH"
D=$(mktemp -d)
row() { # name, then the command; stdin is passed on
  local name=$1 out code
  shift
  out=$("$@" 2>&1) && code=0 || code=$?
  printf '%s\t%s [exit %s]\n' "$name" "$(printf '%s' "$out" | tr '\n\t' '~ ')" "$code"
}
J="mlr --ijson --ojsonl"
N='[{"g":"a","x":1},{"g":"a","x":null},{"g":"b","x":3},{"g":"a","x":4}]'
E='[{"g":"a","x":1},{"g":"a","x":""},{"g":"b","x":3},{"g":"a","x":4}]'
P='[{"g":"a","x":1},{"g":"a","x":2},{"g":"b","x":3},{"g":"a","x":4}]'
for f in "-f x" "-f x -g g" "-f x -p" "-f x -c" "-f x -p -c -g g"; do
  row "numbers $f" $J fraction $f <<<"$P"
  row "empty $f" $J fraction $f <<<"$E"
  row "null $f" $J fraction $f <<<"$N"
done
row "null first" $J fraction -f x <<<'[{"x":null},{"x":1},{"x":3}]'
row "null first in its group -c" $J fraction -f x -g g -c <<<'[{"g":"a","x":null},{"g":"b","x":1},{"g":"a","x":3}]'
row "every value null" $J fraction -f x <<<'[{"x":null},{"x":null}]'
row "every value empty" $J fraction -f x <<<'[{"x":""},{"x":""}]'
row "null and sum zero" $J fraction -f x <<<'[{"x":null},{"x":1},{"x":-1}]'
row "empty and sum zero" $J fraction -f x <<<'[{"x":""},{"x":1},{"x":-1}]'
row "field absent" $J fraction -f x <<<'[{"y":7},{"x":1},{"x":3}]'
row "null in another field" $J fraction -f x <<<'[{"x":1,"y":null},{"x":3,"y":2}]'
row "text abc" $J fraction -f x <<<'[{"x":"abc"},{"x":1}]'
row "text null in JSON" $J fraction -f x <<<'[{"x":"null"},{"x":1}]'
row "true" $J fraction -f x <<<'[{"x":true},{"x":1}]'
row "map" $J fraction -f x <<<'[{"x":{}},{"x":1}]'
row "CSV with an empty value" mlr --icsv --ojsonl --allow-ragged-csv-input fraction -f x <<<$'x,y\n1,a\n,b\n3,c'
row "CSV with the word null" mlr --icsv --ojsonl fraction -f x <<<$'x,y\n1,a\nnull,b\n3,c'
row "JSON null to CSV" mlr --ijson --ocsv fraction -f x <<<"$N"
row "JSON empty to CSV" mlr --ijson --ocsv fraction -f x <<<"$E"
row "JSON Lines null" mlr --ijsonl --ojsonl fraction -f x <<<$'{"x":1}\n{"x":null}\n{"x":3}'
row "YAML null" mlr --iyaml --ojsonl fraction -f x <<<$'- x: 1\n- x: null\n- x: 3'
row "null assigned in put" mlr --icsv --ojsonl put '$x = $x == 2 ? null : $x' then fraction -f x <<<$'x\n1\n2\n3'
sed 's/null/""/g' test/input/json-null-values.json >"$D/void.json"
for c in "" "-c"; do
  row "test input with empties $c" mlr --ijson --ojsonl fraction -f x,y $c "$D/void.json"
  row "test input with nulls $c" mlr --ijson --ojsonl fraction -f x,y $c test/input/json-null-values.json
done
# the verbs beside it
for v in "stats1 -a sum,mean,count -f x" "merge-fields -k -a sum,count -f x -o o" "step -a delta,rsum,ratio -f x" \
  "bar -f x --lo 0 --hi 10" "histogram -f x --lo 0 --hi 10 --nbins 2" "top -f x" "sparkline -f x" "rank -f x" \
  "--seed 1 bootstrap-ci -a mean -f x -n 20"; do
  case $v in --seed*) pre="--seed 1"; v=${v#--seed 1 } ;; *) pre= ;; esac
  row "twin empty: $v" mlr $pre --ijson --ojsonl $v <<<"$E"
  row "twin null: $v" mlr $pre --ijson --ojsonl $v <<<"$N"
done
rm -rf "$D"
