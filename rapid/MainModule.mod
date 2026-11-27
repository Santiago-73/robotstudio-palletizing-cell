MODULE MainModule
    ! Palletizing cell 
    ! Box 1: conveyor 2 -> euro pallet (4-2 pattern, 2 layers)
    ! Box 2: conveyor 1 -> table (3x2 stack) -> half pallet (2x2, 3 layers, liner between layers)
 
    !Targets 
    CONST jointtarget jHome := [[0,0,0,0,90,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pHome:=[[1676.913,0,1697.5],[0.707106781,-0.707106781,0,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST jointtarget jAboveTable := [[-66.89,-9.66,28.09,0,71.49,23.11],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! Pick targets: centre of the box top surface at the end of each conveyor
    CONST robtarget pPickBox1:=[[564.601,563.986,181.835],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pPickBox2:=[[379.605429759,580.172,181.834999989],[0,0,1,0],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! Base targets: at the CENTRE of the top surface of each object
    CONST robtarget pPlaceBase1:=[[400,600,0],[0,1,0,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pPlaceBase2:=[[300,400,0],[0,0.707106781,0.707106781,0],[-2,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pTableBase:=[[300,250,0],[0,0.707106781,0.707106781,0],[-1,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! Liner pick: centre of the liner top surface
    CONST robtarget pPickLiner:=[[400,270,0],[0,1,0,0],[-2,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    !Dimension
    CONST num BoxHeight := 200;
    CONST num LinerThickness := 10;
    CONST num ApproachHeight := 250;
    CONST num StackApproachHeight := 500;

    !Box 1 / Euro pallet 
    CONST num Box1PerLayer := 6;
    CONST num Box1Layers := 2;
    ! Centre of each box relative to the CENTRE of the euro pallet (4-2 pattern)
    CONST num Box1X{6} := [-250, -250, 125, 125, 125, 125];
    CONST num Box1Y{6} := [-250, 250, -375, -125, 125, 375];
    CONST num Box1Rot{6} := [90, 90, 0, 0, 0, 0];

    !Box 2 / Table (3x2 stack)
    CONST num StackSize := 6;
    ! Centre of each box relative to the CENTRE of the table (box 1 = root)
    CONST num TableX{6} := [-65, -65, -65, 65, 65, 65];
    CONST num TableY{6} := [0, -130, 130, -130, 0, 130];
    ! Stack pick point (slightly towards the root box)
    CONST num StackCenterX := -10;
    CONST num StackCenterY := 0;

    !Box 2 / Half pallet (2x2 stacks, 3 layers)
    CONST num StacksPerLayer := 4;
    CONST num Box2Layers := 3;
    ! Centre of each stack relative to the CENTRE of the half pallet
    CONST num PalletStackX{4} := [-130, 130, -130, 130];
    CONST num PalletStackY{4} := [-195, -195, 195, 195];
    ! Liner position relative to the CENTRE of the half pallet
    CONST num Pallet2CenterX := 0;
    CONST num Pallet2CenterY := 0;

    !Vacuum
    CONST num VacuumBuildTime := 1;
    CONST num VacuumTimeout := 2;

    !Speeds
    CONST speeddata vFast := [1000, 500, 5000, 1000];
    CONST speeddata vMedium := [500, 500, 5000, 1000];
    CONST speeddata vSlow := [200, 500, 5000, 1000];

    !Payloads
    PERS loaddata loadBox1 := [2, [0, 0, 100], [1, 0, 0, 0], 0, 0, 0];
    PERS loaddata loadBox2 := [0.4, [0, 0, 100], [1, 0, 0, 0], 0, 0, 0];
    PERS loaddata loadStack := [2.4, [0, 0, 100], [1, 0, 0, 0], 0, 0, 0];
    PERS loaddata loadLiner := [1, [0, 0, 5], [1, 0, 0, 0], 0, 0, 0];

    !State
    VAR num box1Count := 0;
    VAR num tableCount := 0;
    VAR num stackCount := 0;
    VAR num layer2Count := 0;
    VAR bool pallet1Full := FALSE;
    VAR bool pallet2Full := FALSE;

    !=====================================================================
    ! Main: only controls the flow
    PROC Main()
        Init;
        WHILE TRUE DO
            CheckOperator;
            IF StackReady() THEN
                HandleStack;
            ENDIF
            IF Box1Ready() THEN
                HandleBox1;
            ENDIF
            IF Box2Ready() THEN
                HandleBox2;
            ENDIF
            WaitTime 0.05;
        ENDWHILE
    ENDPROC

    PROC Init()
        Reset DO_VacuumOn;
        Reset DO_StackMode;
        box1Count := 0;
        tableCount := 0;
        stackCount := 0;
        layer2Count := 0;
        pallet1Full := FALSE;
        pallet2Full := FALSE;
        TPErase;
        MoveAbsJ jHome \NoEOffs, vFast, fine, tVacuumTool;
        PulseDO DO_NewBox1;
        PulseDO DO_NewBox2;
        PulseDO DO_NewLiner;
    ENDPROC

    ! Conditions (conveyor 1 = box 2, conveyor 2 = box 1)
    FUNC bool Box1Ready()
        RETURN (DI_BoxAtConv2 = 1) AND (pallet1Full = FALSE);
    ENDFUNC

    FUNC bool Box2Ready()
        RETURN (DI_BoxAtConv1 = 1) AND (tableCount < StackSize);
    ENDFUNC

    FUNC bool StackReady()
        RETURN (tableCount = StackSize) AND (pallet2Full = FALSE);
    ENDFUNC

    ! Box 1: conveyor 2 -> euro pallet
    PROC HandleBox1()
        ! Always pass through home before and after the euro pallet zone
        ! (avoids wrist flips between the two sides of the cell)
        MoveAbsJ jHome \NoEOffs, vFast, fine, tVacuumTool;
        PickAt pPickBox1, wobjConveyor2, loadBox1;
        PulseDO DO_NewBox2;
        box1Count := box1Count + 1;
        PlaceBox1 box1Count;
        MoveAbsJ jHome \NoEOffs, vFast, fine, tVacuumTool;

        IF box1Count = Box1PerLayer * Box1Layers THEN
            pallet1Full := TRUE;
            TPWrite "Pallet 1 FULL. Replace it and confirm (DI_Pallet1Replaced).";
        ENDIF
    ENDPROC

    PROC PlaceBox1(num boxNumber)
        VAR num layer;
        VAR num idx;
        VAR robtarget pPlace;

        layer := (boxNumber - 1) DIV Box1PerLayer + 1;
        idx := (boxNumber - 1) MOD Box1PerLayer + 1;
        pPlace := RelTool(Offs(pPlaceBase1, Box1X{idx}, Box1Y{idx}, layer * BoxHeight), 0, 0, 0 \Rz:=Box1Rot{idx});
        PlaceAt pPlace, wobjPallet1;
    ENDPROC

    ! Box 2: conveyor 1 -> table
    PROC HandleBox2()
        PickAt pPickBox2, wobjConveyor1, loadBox2;
        PulseDO DO_NewBox1;
        tableCount := tableCount + 1;
        ! Boxes 2-6 are attached to the first box so the stack moves as one
        IF tableCount > 1 THEN
            Set DO_StackMode;
        ENDIF
        PlaceAt Offs(pTableBase, TableX{tableCount}, TableY{tableCount}, BoxHeight), wobjTable;
        Reset DO_StackMode;
    ENDPROC

    ! Stack of 6: table -> half pallet (+ liner / pallet full)
    PROC HandleStack()
        VAR num layerBase;

        PickAt Offs(pTableBase, StackCenterX, StackCenterY, BoxHeight), wobjTable, loadStack \Approach:=StackApproachHeight;
        tableCount := 0;
        stackCount := stackCount + 1;
        layerBase := layer2Count * (BoxHeight + LinerThickness);
        PlaceAt Offs(pPlaceBase2, PalletStackX{stackCount}, PalletStackY{stackCount}, layerBase + BoxHeight), wobjPallet2 \Approach:=StackApproachHeight;

        IF stackCount = StacksPerLayer THEN
            stackCount := 0;
            layer2Count := layer2Count + 1;
            IF layer2Count < Box2Layers THEN
                PlaceLiner;
            ELSE
                pallet2Full := TRUE;
                TPWrite "Pallet 2 FULL. Replace it and confirm (DI_Pallet2Replaced).";
            ENDIF
        ENDIF
    ENDPROC

    PROC PlaceLiner()
        ! Liner stand is on the other side of the cell: go through home
        MoveAbsJ jHome \NoEOffs, vFast, fine, tVacuumTool;
        PickAt pPickLiner, wobjLinner, loadLiner;
        MoveAbsJ jHome \NoEOffs, vFast, z200, tVacuumTool;
        ! Fixed posture above the half pallet (avoids wrist flip)
        MoveAbsJ jAboveTable \NoEOffs, vFast, fine, tVacuumTool;
        PulseDO DO_NewLiner;
        PlaceAt RelTool(Offs(pPlaceBase2, Pallet2CenterX, Pallet2CenterY, layer2Count * (BoxHeight + LinerThickness)), 0, 0, 0), wobjPallet2;
    ENDPROC

    ! Operator confirmation (pallet replaced)
    PROC CheckOperator()
        IF (pallet1Full = TRUE) AND (DI_Pallet1Replaced = 1) THEN
            ! Simulation: remove the boxes of the replaced pallet
            Set DO_ClearPallet1;
            WaitTime 1;
            Reset DO_ClearPallet1;
            pallet1Full := FALSE;
            box1Count := 0;
            TPWrite "Pallet 1 replaced. Continuing.";
            ! Wait until the button is released
            WaitDI DI_Pallet1Replaced, 0;
        ENDIF
        IF (pallet2Full = TRUE) AND (DI_Pallet2Replaced = 1) THEN
            ! Simulation: remove the boxes and liners of the replaced pallet
            Set DO_ClearPallet2;
            WaitTime 5;
            Reset DO_ClearPallet2;
            pallet2Full := FALSE;
            stackCount := 0;
            layer2Count := 0;
            TPWrite "Pallet 2 replaced. Continuing.";
            ! Wait until the button is released
            WaitDI DI_Pallet2Replaced, 0;
        ENDIF
    ENDPROC

    ! Generic pick / place (optional approach height)
    PROC PickAt(robtarget pTarget, PERS wobjdata wobjTarget, PERS loaddata payload \num Approach)
        VAR num approachZ;

        approachZ := ApproachHeight;
        IF Present(Approach) approachZ := Approach;

        MoveJ Offs(pTarget, 0, 0, approachZ), vFast, z50, tVacuumTool \WObj:=wobjTarget;
        MoveL pTarget, vSlow, fine, tVacuumTool \WObj:=wobjTarget;
        GripOn;
        GripLoad payload;
        MoveL Offs(pTarget, 0, 0, approachZ), vMedium, fine, tVacuumTool \WObj:=wobjTarget;
    ENDPROC

    PROC PlaceAt(robtarget pTarget, PERS wobjdata wobjTarget \num Approach)
        VAR num approachZ;

        approachZ := ApproachHeight;
        IF Present(Approach) approachZ := Approach;

        MoveJ Offs(pTarget, 0, 0, approachZ), vFast, z50, tVacuumTool \WObj:=wobjTarget;
        MoveL pTarget, vSlow, fine, tVacuumTool \WObj:=wobjTarget;
        GripOff;
        GripLoad load0;
        MoveL Offs(pTarget, 0, 0, approachZ), vMedium, fine, tVacuumTool \WObj:=wobjTarget;
    ENDPROC

    ! Vacuum gripper
    PROC GripOn()
        Set DO_VacuumOn;
        ! Let the vacuum build up, then require confirmation
        WaitTime VacuumBuildTime;
        WaitDI DI_VacuumOk, 1 \MaxTime:=VacuumTimeout;
    ENDPROC

    PROC GripOff()
        Reset DO_VacuumOn;
        WaitDI DI_VacuumOk, 0 \MaxTime:=VacuumTimeout;
    ENDPROC

ENDMODULE
