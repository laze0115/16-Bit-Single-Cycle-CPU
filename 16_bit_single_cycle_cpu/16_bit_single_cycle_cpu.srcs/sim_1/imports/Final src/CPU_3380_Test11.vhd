library ieee;
use ieee.std_logic_1164.all;

entity CPU_3380_Test is
end entity CPU_3380_Test;

architecture mixed of CPU_3380_Test is
    constant tick : time := 10 ns;
    constant RUN_TIME : integer := 30; -- Increased to allow all test cases to finish
    signal reset, clock : std_logic;
    signal mem_dump : std_logic := '0';
begin
    uut : entity work.CPU_3380
        port map(
            clk         => clock,
            clear       => reset,
            mem_dump    => mem_dump
        );

    driver : process is
    begin
        -- reset the system
        reset <= '0'; 
        wait for 10 ns;
        reset <= '1';

        for i in  1 to RUN_TIME loop
            wait for tick;
        end loop;
        
        -- Test Program (Comprehensive Cases):
        -- 1. ADDI r1, r0, 5    ; Initialize r1 = 5
        -- 2. ADDI r2, r0, 5    ; Initialize r2 = 5
        -- 3. ADDI r3, r0, 10   ; Initialize r3 = 10
        -- 4. ADD  r4, r1, r2   ; r4 = 5 + 5 = 10
        -- 5. SUB  r5, r3, r1   ; r5 = 10 - 5 = 5
        -- 6. SUBI r6, r3, 2    ; r6 = 10 - 2 = 8
        -- 7. AND  r7, r1, r3   ; r7 = 5 AND 10 = 0
        -- 8. OR   r8, r1, r3   ; r8 = 5 OR 10 = 15
        -- 9. SLT  r9, r1, r3   ; r9 = 1 (since 5 < 10)
        -- 10. SW  r3, 0(r0)    ; Store r3 (10) into memory at address 0
        -- 11. LW  r10, 0(r0)   ; Load memory address 0 into r10 (r10 = 10)
        -- 12. BNE r1, r2, 2    ; Branch if r1 != r2 (5 != 5 is false, no branch)
        -- 13. BNE r1, r3, 2    ; Branch if r1 != r3 (5 != 10 is true, branches over next instruction)
        -- 14. ADDI r11, r0, 99 ; This should be skipped by the branch
        -- 15. JMP 17           ; Jump to instruction 17
        -- 16. ADDI r12, r0, 99 ; This should be skipped by the jump
        -- 17. ADDI r13, r0, 77 ; Jump target

        wait;
    end process driver;

    clock_p : process is
    begin
        for i in 0 to 100 loop -- Increased to ensure clock keeps ticking for the whole program
            clock <= '0'; wait for tick/2;
            clock <= '1'; wait for tick/2;
        end loop;
        wait;
    end process clock_p;
end architecture mixed;