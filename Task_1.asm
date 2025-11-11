.model tiny
org 100h

.code

start:  
    
    ; open file
    xor ax, ax
    mov ah, 3Dh
    mov cx, 0h
    lea dx, file_name
    int 21h
    
    ; set data
    mov handle, ax      
    mov prev_char, 0Ah 
    mov empty_rows_num, 0
    
    read_loop: 
        ; read data block         
        xor ax, ax
        mov ah, 3Fh  
        mov bx, handle
        mov cx, 256
        lea dx, buffer
        int 21h   
        
        ; if end of file
        cmp ax, 0
        je read_end   
        
        mov cx, ax 
        lea si, buffer 
        ; searching empty rows
        search_loop:
            mov dl, [si]
            
            ; compare char with caretka
            cmp dl, 0Dh
            jne add_char_to_prev
            
            ; if prev_char is line feed then double \n
            cmp prev_char, 0Ah
            jne add_char_to_prev  
            
            ; found empty row
            inc empty_rows_num
            
            add_char_to_prev:
            ; moving saving current char and moving to the next
            mov prev_char, dl 
            inc si
            
            loop search_loop             
        
    read_end:
    
    ; printing number of empty rows
    mov bx, empty_rows_num
    call itoa
    call print_num 
    
    ; closing file
    xor ax, ax
    mov ah, 3Eh
    mov bx, handle
    int 21h
    
    ret 
    
itoa:
    mov cx, 6
    lea di,output_num_str 
    clear_loop:
        mov [di],0
        inc di
        loop clear_loop
    mov output_num_str_length, 0
    mov cx, 10 
    mov ax, bx 
    xor dx, dx
    std
    lea di, output_num_str
    add di, 5
       
    itoa_loop:
        xor dx,dx
        div cx
        xchg dx,ax
        add ax, '0'
        stosb  
        xchg dx,ax 
        inc output_num_str_length
        cmp ax, 0 
        jg itoa_loop  
   
ret
        
print_num: 
  cld
  xor dx, dx
  lea si, output_num_str
  xor ch,ch 
  mov cl, output_num_str_length
  
  add si, 6  
  xor bh,bh
  mov bl, output_num_str_length
  sub si, bx
  
  print_loop:
    lodsb
    mov dl, al
    mov ax, 0200h
    int 21h
    loop print_loop
    
ret  
   
file_name db "failik.txt",0

handle dw ?    

prev_char db ?  

empty_rows_num dw ? 

output_num_str db 6 dup('0')
output_num_str_length db ?

buffer db 256 dup(?) 
end start  
