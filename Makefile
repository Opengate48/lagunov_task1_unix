all: myprogram
 
myprogram: sparse.c
	gcc -Wall -Wextra -std=c11 -O2 -o myprogram sparse.c
 
clean:
	rm -f myprogram fileA fileB fileC fileD fileA.gz fileB.gz result.txt
 
.PHONY: all clean
