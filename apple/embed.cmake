# A piece's page as a C array, built into the binary (an iPad extension has
# no plug-in folder to find a file in):
#
#   cmake -DIN=index.html -DOUT=mypiece_page.c -DSYMBOL=mypiece_page -DNAME=MyPiece -P embed.cmake
#
# gives `const unsigned char mypiece_page_html[]` (NUL-terminated) and
# `const unsigned int mypiece_page_html_len`.
file(READ "${IN}" hex HEX)
string(LENGTH "${hex}" n)
math(EXPR len "${n} / 2")
string(REGEX REPLACE "([0-9a-f][0-9a-f])" "0x\\1," bytes "${hex}")
file(WRITE "${OUT}" "/* Generated from ${IN}: ${NAME}'s page, built in. */\nconst unsigned char ${SYMBOL}_html[] = {${bytes}0x00};\nconst unsigned int ${SYMBOL}_html_len = ${len};\n")
