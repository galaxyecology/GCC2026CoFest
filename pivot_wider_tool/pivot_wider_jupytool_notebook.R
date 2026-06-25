#Date : 22/05/2024
#Author : Seguineau Pauline & Yvan Le Bras 

#Load libraries
library(tidyr)

#load file 

args = commandArgs(trailingOnly=TRUE) 
if (length(args)==0)
{
  stop("This tool needs at least one argument")
}else{
  input_file <- args[1]
}


file = read.table(input_file,header=T, sep = "\t")

#Run pivot_wider function
pivot_file = pivot_wider(data = file,
                        names_from = phylum_class_order_family_genus_specificEpithet,
                        values_from = individualCount,
                        values_fill = 0,
                        values_fn = sum)

#Replace all occurences >= 1 by 1 to have only presence (1) or absence (0) data
for(c in 3:length(pivot_file)){
    pivot_file[c][pivot_file[c]>=1] <- 1}

write.table(pivot_file, "pivot_file.tabular", sep = "\t", quote = F, row.names = F)

