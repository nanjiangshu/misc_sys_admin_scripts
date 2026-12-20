#!/usr/bin/awk -f
function isnum(x){return(x==x+0)}
BEGIN{
    split("B KB MB GB TB PB",type)
}
{
    y = 0;
    if(isnum($1)){
        x = $1;
        # pick the largest unit that keeps the value >= 1; stop at bytes so
        # 0 (empty file) and fractions do not divide by zero or loop forever
        for(i=5; i>0 && x < 2^(10*i); i--){
        }
        y = x / 2^(10*i);
        if(i == 0){
            printf ("%d %s\n", y, type[1]);
        } else{
            printf ("%.1f %s\n", y, type[i+1]);
        }
    }
}
END{
    }


