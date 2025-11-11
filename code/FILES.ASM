.model small

.stack 100h

.data 
   
file_name_buffer db 50
file_name_size db ?
file_name db 50 dup(?)   

mes_input db "Input File Name: ", '$'
mes_output db "Number of Empty Rows: ", '$'   
mes_file_opened db "Opened File: ", '$'
new_line db 0Dh, 0Ah, '$'
mes_error_offset dw ?
mes_error_file_not_found db "Error: File Not Found!", 0Dh, 0Ah, '$'
mes_error_path_not_found db "Error: Path Not Found!", 0Dh, 0Ah, '$' 
mes_error_no_handles db "Error: Too Many Open Files!", 0Dh, 0Ah, '$' 
mes_error_access_denied db "Error: Access Denied!", 0Dh, 0Ah, '$' 
mes_error_file db "Error: File Error!", 0Dh, 0Ah, '$'  
 
handle dw ?    

prev_char db ?  

empty_rows_num dw ? 

output_num_str db 6 dup('0')
output_num_str_length db ? 

buffer_size dw 256

buffer db 256 dup(?)         
     
.code 

start proc near              
    mov ax, @data
    mov es, ax 
               
    ; try to get file name from command line
    mov si, 80h
    xor cx, cx
    mov cl, ds:[si] 
    cmp cx, 0
    je .input_file_name
    
    inc si  
    inc si
    lea di, file_name
    
    .comm_line_loop:
        lodsb
        cmp al, 0Dh
        je .open_comm_line_file
        stosb
        loop .comm_line_loop 
        
    .open_comm_line_file: 
    mov ax, @data
    mov es, ax 
    mov ds, ax
    mov byte ptr es:[di], 0 
    xor ax, ax
    mov ah, 3Dh
    mov cx, 0h
    lea dx, file_name
    int 21h
    jnc no_e1
    call file_error
    no_e1: 
              

    jmp .reading 
          
    
    ; input
    .input_file_name: 
    mov ax, @data
    mov es, ax 
    mov ds, ax
    xor ax, ax
    mov ah, 09h
    lea dx, mes_input
    int 21h
    
    xor ax, ax
    mov ah, 0Ah
    lea dx, file_name_buffer
    int 21h 
    
    xor ax, ax
    mov ah, 09h
    lea dx, new_line
    int 21h
    
    ; creating ASCIIZ file name
    lea di, file_name
    xor ax, ax
    mov al, file_name_size
    add di, ax
    mov byte ptr [di], 0   
    
    ; open file
    xor ax, ax
    mov ah, 3Dh
    mov cx, 0h
    lea dx, file_name
    int 21h
    jnc no_e2
    call file_error
    no_e2: 
    
    
    .reading: 
    ; set data
    mov handle, ax      
    mov prev_char, 0Ah 
    mov empty_rows_num, 0  
    
    ; printing opened file name
    xor ax, ax
    mov ah, 09h
    lea dx, mes_file_opened  
    int 21h
    
    xor cx, cx
    mov cl, file_name_size 
    lea si, file_name 
    .printing_file_name_loop:
        xor ax, ax
        mov ah, 02h
        xor dx, dx
        mov dl, [si]
        inc si
        int 21h
        cmp byte ptr [si], 0
        jne .printing_file_name_loop
        
    xor ax, ax
    mov ah, 09h
    lea dx, new_line
    int 21h
    
    
    .read_loop: 
        ; read data block         
        xor ax, ax
        mov ah, 3Fh  
        mov bx, handle
        mov cx, buffer_size
        lea dx, buffer
        int 21h
        jnc no_e3
        call file_error   
        no_e3:
        ; if end of file
        cmp ax, 0
        je .read_end   
          
        mov cx, ax 
        mov al, 0Dh
        lea di, buffer 
        
        
        ; searching empty rows
        .search_loop:
            mov dl, [di]
            
            ; compare char with caretka
            cmp dl, 0Dh
            jne add_char_to_prev
            
            ; if prev_char is line feed then double \n
            cmp prev_char, 0Ah
            jne add_char_to_prev  
            
            ; found empty row
            inc empty_rows_num
            
            add_char_to_prev:
            ; saving current char and moving to the next
            mov prev_char, dl 
            inc di
            
            loop .search_loop 
            
        jmp .read_loop            
        
    .read_end:
    
    ; printing number of empty rows
    mov bx, empty_rows_num
    xor ax, ax
    mov ah, 09h
    lea dx, mes_output
    int 21h
    call itoa
    call print_num 
    
    ; closing file
    xor ax, ax
    mov ah, 3Eh
    mov bx, handle
    int 21h 
    jc file_error
    prog_end: 
    mov ax, 4C00h
    int 21h
    ret   
start endp
    
itoa proc near
    mov cx, 6
    lea di,output_num_str 
    .clear_loop:
        mov byte ptr [di],0
        inc di
        loop .clear_loop
    mov output_num_str_length, 0
    mov cx, 10 
    mov ax, bx 
    xor dx, dx
    std
    lea di, output_num_str
    add di, 5
       
    .itoa_loop:
        xor dx,dx
        div cx
        xchg dx,ax
        add ax, '0'
        stosb  
        xchg dx,ax 
        inc output_num_str_length
        cmp ax, 0 
        jg .itoa_loop  
   
    ret 
itoa endp

        
print_num proc near
  cld
  xor dx, dx
  lea si, output_num_str
  xor ch,ch 
  mov cl, output_num_str_length
  
  add si, 6  
  xor bh,bh
  mov bl, output_num_str_length
  sub si, bx
  
  .print_loop:
    lodsb
    mov dl, al
    mov ax, 0200h
    int 21h
    loop .print_loop
    
    ret
print_num endp 

file_error proc near
    mov mes_error_offset, offset mes_error_file
     
    cmp ax, 02h  
    jne .e_2
    mov  mes_error_offset, offset mes_error_file_not_found 
    
    .e_2:
    cmp ax, 03h  
    jne .e_3
    mov  mes_error_offset, offset mes_error_path_not_found 
    
    .e_3:    
    cmp ax, 04h  
    jne .e_4
    mov  mes_error_offset, offset mes_error_no_handles
    
    .e_4: 
    cmp ax, 05h  
    jne .print_error
    mov  mes_error_offset, offset mes_error_access_denied
    
    .print_error:
    xor ax, ax
    mov ah, 09h
    mov dx, mes_error_offset
    int 21h 
    
    mov ax, 4C00h
    int 21h 
       
file_error endp
                                           


end start  
