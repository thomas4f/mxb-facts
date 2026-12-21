$ curl -A mxb-facts-fetch/1.0 -sSL https://raw.githubusercontent.com/Frostn1/frost-converter/918036e52e64e1dc5e8b5e010b9d411f1b286e42/README.md | cat -n; echo '== Frostn1/mxb-app README'; git -C $SRC show $T:README.md | grep -niE 'fbx3edf|converter'
     1	# frost-converter
     2	Frost Converter releases
== Frostn1/mxb-app README
(exit 1)
