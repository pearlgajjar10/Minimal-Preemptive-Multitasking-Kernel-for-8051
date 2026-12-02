;MINIMAL PREEMPTIVE MULTITASKING KERNEL

	T1_SP DATA 30H ;general purpose RAM ~30H
	T2_SP DATA 31H ;DATA assigns RAM address 31H to T2_SP
	T3_SP DATA 32H ;3 independent SP for 3 tasks
	CURR_TASK DATA 33H     
	FAULT_FLAG DATA 34H      
	SYS_COUNT DATA 35H ;0 to 9 
	DEBOUNCE DATA 36H ;filters mechanical noise (for pushbutton)    
	T1_TICK DATA 37H ;increases count till task 1 completed   
	T2_TICK DATA 38H     
	T3_TICK DATA 39H     

ORG 0000H 
LJMP BOOT ;for initial set of operations

ORG 000BH ; timer 0 interrupt vector (10ms tick) 
LJMP SCHEDULER ;task manager/ context switching

ORG 0050H   
	BOOT: 

	CLR A 
	MOV FAULT_FLAG, A 
	MOV SYS_COUNT, A 
	MOV DEBOUNCE, A 
	MOV T1_TICK, A 
	MOV T2_TICK, A 
	MOV T3_TICK, A 
	MOV CURR_TASK, A ;optimized variable clearance
		
	SETB P3.2 ; configure P3.2 (push-button) as input 
	SETB P3.7 ; initialize fault LED OFF (5V-5V=0)
		
	MOV P2, #0FFH ; initialize P2 digits off (for selection lines)
	MOV P1, #0FFH ; initialize P1 data off (common anode)

; TIMER CONFIGURATION 
	MOV TMOD, #21H ; T1=Mode 2, T0=Mode 1 
	MOV TH1, #0FDH ; 9600 baud at 11.0592 MHz 
	MOV SCON, #50H ; SM 1: 8-bit UART, variable baud rate
	SETB TR1 ; start timer 1 
		
	MOV TH0, #0DCH ; 10ms Tick Reload 
	MOV TL0, #00H 

; SYNTHETIC STACK GENERATION / CONTEXT FORGING 
; Task 3 Stack (Bank 3) 
	MOV SP, #60H             
	MOV A, #LOW(TASK3) ;extracts lower 8 bits of the 16-bit ROM      
	PUSH 0E0H ;acc value pushed to 61H              
	MOV A, #HIGH(TASK3) ;upper 8 bits     
	PUSH 0E0H ;acc value pushed to 62H              
	CLR A                   
	PUSH 0E0H  ;for A            
	PUSH 0E0H  ;for B        
	MOV A, #18H ; PSW = Bank 3 
	PUSH 0E0H               
	CLR A 
	PUSH 0E0H ;for DPH               
	PUSH 0E0H ;for DPL      
	MOV T3_SP, SP ; forged stacks         
 
; Task 2 Stack (Bank 2) 
	MOV SP, #50H             
	MOV A, #LOW(TASK2) 
	PUSH 0E0H               
	MOV A, #HIGH(TASK2) 
	PUSH 0E0H               
	CLR A 
	PUSH 0E0H               
	PUSH 0E0H               
	MOV A, #10H ; PSW = Bank 2 
	PUSH 0E0H               
	CLR A 
	PUSH 0E0H               
	PUSH 0E0H               
	MOV T2_SP, SP 
 
; Task 1 Stack (Bank 1) 
	MOV SP, #40H             
	MOV T1_SP, SP ;task 1 executes initially thus no forged stacks
 
; KERNEL START
	MOV PSW, #08H ; Force Bank 1 
	SETB TR0                 
	SETB ET0                 
	SETB EA                 
	LJMP TASK1 ;exits boot section of the code             

; PREEMPTIVE SCHEDULER 
	SCHEDULER: 
	CLR TR0 ;manual reset for 16-bit timer (10ms)             
	MOV TH0, #0DCH           
	MOV TL0, #00H ; values for 10ms
	SETB TR0 

	PUSH 0E0H ;saves ACC on stack (when timer stops)              
	PUSH 0F0H ;B register             
	PUSH 0D0H ;PSW        
	PUSH 82H ;DPL (DPTR)                
	PUSH 83H ;DPH (DPTR)               

	INC T1_TICK 
	INC T2_TICK 
	INC T3_TICK ;increments 10ms software tick counters for all three tasks 

	MOV A, CURR_TASK 
	CJNE A, #00H, CHK_T2 ;checks if current executing task is task 1 (00H)
	MOV T1_SP, SP           
	MOV SP, T2_SP ;replaces TASK 1 with TASK 2 data          
	MOV CURR_TASK, #01H ;TASK 2 becomes the current task now
	SJMP RESTORE ;for TASK 2's saved values off the stack
	
	CHK_T2: 
	CJNE A, #01H, CHK_T3 
	MOV T2_SP, SP           
	MOV SP, T3_SP           
	MOV CURR_TASK, #02H 
	SJMP RESTORE 
	
	CHK_T3: 
	MOV T3_SP, SP           
	MOV SP, T1_SP           
	MOV CURR_TASK, #00H 

	RESTORE: 
	POP 83H                 
	POP 82H                 
	POP 0D0H                 
	POP 0F0H                 
	POP 0E0H                 
	RETI                     

; TASK 1: FAULT MONITOR (Bank 1) 
	TASK1: 
	MOV A, T1_TICK 
	JZ TASK1 ;checks for new TICK                
	DEC T1_TICK ;ensures task 1 runs only once           

	JB P3.2, BTN_RELEASED ;checks if pushbutton is pressed 

	INC DEBOUNCE 
	MOV A, DEBOUNCE 
	CJNE A, #03H, TASK1     
	MOV DEBOUNCE, #03H ;button should remain pressed for 3 consecutive ticks     
	MOV FAULT_FLAG, #01H ; set fault flag on button press 
	SJMP TASK1 

	BTN_RELEASED: ;pushbutton not pressed
	MOV DEBOUNCE, #00H 
	MOV FAULT_FLAG, #00H ; clear fault flag when released 
	SJMP TASK1 

; TASK 2: 7-SEGMENT 0-9 COUNTER & FAULT LED (Bank 2) 
	TASK2: 
	MOV A, FAULT_FLAG 
	JNZ T2_FAULT ;stops counting if fault detected        

	CLR EA ;disables interrupts when task is initializing                  
	MOV A, T2_TICK 
	CLR C ;clears carry
	SUBB A, #64H ; 64H = 100 ticks step 
	JC T2_REFRESH ;decides wether to move to next digit or hold on            
	
	MOV T2_TICK, #00H ;resets back to 0    
	INC SYS_COUNT 
	MOV A, SYS_COUNT 
	CJNE A, #0AH, T2_REFRESH ; 0AH = Decimal 10 
	MOV SYS_COUNT, #00H ;for 9 to 0 switch   

	T2_REFRESH: ;normal operation
	SETB EA 
    SETB P3.7 ; ensures fault LED OFF during normal operation
	MOV P1, #0FFH ; hardware blanking interval for COMMON ANODE
	MOV P2, #0F7H ; digit 4 select (GPIO kit)
	MOV A, SYS_COUNT 
	MOV DPTR, #SEG_DATA     
	MOVC A, @A+DPTR ;LUT for COMMON ANODE
	MOV P1, A               
	SJMP TASK2 

	T2_FAULT: 
	MOV P1, #0FFH 
	MOV P2, #0F7H 
	MOV P1, #0C0H ; displays '0' (Common Anode) on 7-segment
	CLR P3.7      ; sinks current to turn ON fault LED on P3.7
	MOV SYS_COUNT, #00H 
	MOV T2_TICK, #00H 
	SJMP TASK2 

; TASK 3: UART TELEMETRY (Bank 3) 
	TASK3: 
	CLR EA                   
	MOV A, T3_TICK 
	CLR C 
	SUBB A, #64H ;update every 1 second (100 ticks)
	JC T3_YIELD ;jumps if 100 ticks have not passed
	MOV T3_TICK, A           
	SETB EA                 

	MOV A, #'C' 
	ACALL SEND_CHAR 
	MOV A, #':' 
	ACALL SEND_CHAR 

	MOV A, SYS_COUNT 
	ADD A, #30H ;BINARY TO ASCII CONVERSION           
	ACALL SEND_CHAR 
    MOV A, #' ' ;separates counts from status
	ACALL SEND_CHAR 

	MOV A, FAULT_FLAG 
	JNZ TX_FAULT ;jump if fault flag is set

	MOV A, #'O' 
	ACALL SEND_CHAR 
	MOV A, #'K' 
	ACALL SEND_CHAR 
	SJMP TX_CRLF 

	TX_FAULT: 
	MOV A, #'F' 
	ACALL SEND_CHAR 
	MOV A, #'A' 
	ACALL SEND_CHAR 
	MOV A, #'U' 
	ACALL SEND_CHAR 
	MOV A, #'L' 
	ACALL SEND_CHAR 
	MOV A, #'T' 
	ACALL SEND_CHAR 

	TX_CRLF: ;for line formatting
	MOV A, #0DH ;moves cursor to left \r
	ACALL SEND_CHAR 
	MOV A, #0AH ;moves cursor to new line \n
	ACALL SEND_CHAR 
	SJMP TASK3 

	T3_YIELD: ;exit untill 1 second passes
	SETB EA 
	SJMP TASK3 

	SEND_CHAR: 
	MOV SBUF, A 
	JNB TI, $ ;if T1 is still 0, it waits untill transmission is completed
	CLR TI 
	RET 

SEG_DATA: ; LUT for common anode 7 segment

	DB 0C0H, 0F9H, 0A4H, 0B0H, 099H, 092H, 082H, 0F8H, 080H, 090H
		
END
