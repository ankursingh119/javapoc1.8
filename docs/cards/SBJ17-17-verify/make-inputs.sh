#!/usr/bin/env bash
# Verify SBJ17-17: the input sweep. Writes sweep-*.csv into $1 (Unix line endings, UTF-8 unless named).
set -e
D=$1; mkdir -p "$D"; cd "$D"
H='orderId,productId,region,qty,amount'
w() { printf '%b' "$2" > "sweep-$1.csv"; }
w 01-empty ''
w 02-header-only "$H\n"
w 03-one-row "$H\nA1,P1,EU,2,10.50\n"
w 04-reordered "$H\nA4,P1,US,5,30.00\nA3,P2,US,1,4.00\nA2,P1,EU,3,15.75\nA1,P1,EU,2,10.50\n"
w 05-negative "$H\nN1,P1,EU,-2,10.50\nN2,P1,EU,3,-15.75\n"
w 06-zero "$H\nZ1,P1,EU,0,0.00\n"
w 07-ties "$H\nT1,P1,EU,1,0.005\nT2,P1,EU,1,0.015\nT3,P2,US,1,2.675\nT4,P2,US,1,1.125\n"
w 08-many-decimals "$H\nD1,P1,EU,1,10.123456789\nD2,P1,EU,1,0.1\nD3,P1,EU,1,0.2\n"
w 09-large "$H\nL1,P1,EU,2147483647,99999999999999.99\nL2,P1,EU,1,1\n"
w 10-int-overflow "$H\nO1,P1,EU,2147483648,1.00\n"
w 11-bad-amount "$H\nB1,P1,EU,2,abc\n"
w 12-missing-column "$H\nM1,P1,EU,2\n"
w 13-extra-column "$H\nE1,P1,EU,2,10.50,extra\n"
w 14-empty-region "$H\nR1,P1,,2,10.50\n"
w 15-unicode-region "$H\nU1,P1,\xc3\x89U,2,10.50\nU2,P\xc3\xa9,EU,1,1.00\n"
w 16-crlf "$H\r\nC1,P1,EU,2,10.50\r\nC2,P2,US,1,4.00\r\n"
w 17-spaces "$H\nS1, P1 ,EU, 2 , 10.50 \n"
w 18-exponent "$H\nX1,P1,EU,1,1e2\n"
w 19-comma-decimal "$H\nK1,P1,EU,1,\"10,50\"\n"
w 20-null-word "$H\nQ1,null,EU,1,1.00\n"
w 21-qty-change "$H\nA1,P1,EU,3,10.50\n"
w 22-amount-change "$H\nA1,P1,EU,2,10.51\n"
w 23-region-change "$H\nA1,P1,US,2,10.50\n"
w 24-product-change "$H\nA1,P9,EU,2,10.50\n"
w 25-dup-order "$H\nA1,P1,EU,2,10.50\nA1,P1,EU,2,10.50\n"
ls | wc -l
