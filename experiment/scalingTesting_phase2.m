% Busenur & Nurullah May 2025
% Note:  change the line 216 before the real exp accuracy = 1; %0 olarak değiştir. Şimdi deneme olsun diye hep accuracy 1 olarak kaydedilecek


%% Main Loop


% ITI
% fixationCross(ITI, screenData); Bunun olmaması gerek sanki,
% runCD_encoding zaten retention interval ile bitiyor.
imageIndex = designMatrix_VC(iTrial, 2);

% Saturation Test çağır
[scalingTestOutput] = scalingTest(iTrial, startIdx, designMatrix_VC, ISI, scaling_duration, ifi, originalStimulusSet, numSteps_scaling, textures_scaling, imageIndex, scalingWheelRadius, screenData, textureTargetIndex_scaling, feedbackDuration);

% ITI tekrar
fixationCross(ITI, screenData);




%% --------Functions----

function [scalingTestOutput] = scalingTest(iTrial, startIdx, designMatrix_VC, ISI, scaling_duration, ifi, originalStimulusSet, numSteps_scaling, textures_scaling, imageIndex, scalingWheelRadius, screenData, textureTargetIndex_scaling, feedbackDuration)
        window = screenData.window;
        xCenter = screenData.center(1);
        yCenter = screenData.center(2);
        windowRect = screenData.windowRect;
        pauseKey = screenData.P;
        ESC = screenData.ESC;
        grey = screenData.grey;
        black = screenData.black;
        imageIndex = imageIndex+startIdx-1;

        imageID = designMatrix_VC(iTrial, 2);
        %imageIndex = designMatrix_VC(iTrial, 2);
        dstRect = originalStimulusSet(imageIndex).dstRect;

       
        Screen('FillRect', window, grey);
        fixCrossDimPix = 10; % size of the arms of our fixation cross
        allCoords = [[-fixCrossDimPix fixCrossDimPix 0 0];[0 0 -fixCrossDimPix...
            fixCrossDimPix]]; % Coordinates for the fixation cross
        lineWidthPix = 3; % line width for our fixation cross

        % Showing Fixation Cross  (random time: using interStimInterval_pBlock_pTrial)
        Screen('DrawLines', screenData.window, allCoords, lineWidthPix, screenData.black, screenData.center, 2); % Draw fixation cross
        [~, ISI_onset] = Screen('Flip', window);
        WaitSecs('UntilTime', ISI_onset + ISI - 0.5*ifi);


            % --- Color Wheel and Mouse Movement Section ---
        scaleFactor = 1.6;
        baseSize = 400; % eskiden 256 idi
        maskColor = [1 1 1 0.5];  % Gray with 50% transparency

        scalingWheelRect = CenterRect([0 0 scalingWheelRadius*2 scalingWheelRadius*2], windowRect);
        Screen('FrameOval', window, [128,128,128], scalingWheelRect);

        SetMouse(xCenter,yCenter,window);
        
        angleOffset = rand() * 360;  % random rotation
        buttons = [];
        timeout = 0;
        scaling_index = randi([1, numSteps_scaling]);
        texture_scaling = textures_scaling{imageIndex, scaling_index};
        Screen('DrawTexture', window, texture_scaling, [], dstRect);
        drawCropBox(window, xCenter, yCenter, baseSize, scaleFactor, maskColor);        

        [~, firstTime] = Screen('Flip', window);
        WaitSecs(0.2);
        oldIndex_scaling = 1; 

        while ~any(buttons)
          [curX, curY, buttons] = GetMouse(window);
          curAngle = GetPolarCoordinates(curX,curY,xCenter,yCenter);
        
          % Apply offset → rotate coordinate system
          adjustedAngle = curAngle - angleOffset;
          if adjustedAngle < 0
              adjustedAngle = adjustedAngle + 360;
          end
        
          % Map adjusted angle → index
          scaling_index = round(adjustedAngle / 360 * (numSteps_scaling-1)) + 1;
          scaling_index = max(1, min(numSteps_scaling, scaling_index));
        
        
          if scaling_index ~= oldIndex_scaling
              Screen('FrameOval', window, [128 128 128], scalingWheelRect);
              [dotX1, dotY1] = polar2xy(curAngle,scalingWheelRadius-5,xCenter,yCenter);
              [dotX2, dotY2] = polar2xy(curAngle,scalingWheelRadius+20,xCenter,yCenter);
              Screen('DrawLine', window, [0 0 0], dotX1, dotY1, dotX2, dotY2, 4);
              texture_scaling = textures_scaling{imageIndex, scaling_index};
              Screen('DrawTexture', window, texture_scaling, []);
              drawCropBox(window, xCenter, yCenter, baseSize, scaleFactor, maskColor);

              Screen('Flip', window);
              oldIndex_scaling = scaling_index;
          end
    
          curTime = GetSecs(); 
          if curTime > firstTime + scaling_duration
              timeout = 1;
              break
          end
          % quit key
          [~,~,keys]=KbCheck;
          if keys(KbName('q'))
              break;
          end
        end

        startTime = GetSecs;  % Record the time at loop start

        % Wait up to 1 second for mouse release
        while any(buttons)
            [~,~,buttons] = GetMouse(window);

            % If 1 second has passed, break to show feedback
            if GetSecs - startTime > 1
                break;
            end
        end

        % If still holding after timeout, show warning and wait until release
        if any(buttons)
            feedback_release = 'Please release the mouse button!';
            DrawFormattedText(window, feedback_release, 'center', 'center', black);
            Screen('Flip', window);

            % Now wait until mouse is released
            while any(buttons)
                [~,~,buttons] = GetMouse(window);
                WaitSecs(0.01);  % Small pause to reduce CPU load
            end
        end

      %% Feedback
      Screen('FillRect', window, grey);
      response = scaling_index;    
      targetIndex = textureTargetIndex_scaling(imageIndex, 2);
      propTarget = 100*(128-targetIndex)/128;

 
      if timeout == 1
          accuracy = NaN;
          deviationRate = NaN;
          feedback_correct = 'Please reply faster!';
          DrawFormattedText(window, feedback_correct, 'center', 'center', black);
      elseif abs(response - targetIndex) < numSteps_scaling/10
          accuracy = 1;
          deviationRate = round(abs(response - targetIndex)/numSteps_scaling*100);
          % feedback_correct = 'Correct!';
          % DrawFormattedText(window, feedback_correct, 'center', 200, black);
          % % Screen('DrawTexture', window, targetTexture_scaling, [], dstRect);
      else
          accuracy = 1; %0 olarak değiştir. Şimdi deneme olsun diye hep accuracy 1 olarak kaydedilecek
          deviationRate = round(abs(response - targetIndex)/numSteps_scaling*100);
          % feedbackText = [...
          %     'Incorrect' ...
          %     '\n Deviation: ' num2str(deviationRate) '%'];
          % DrawFormattedText(window, feedbackText, 'center', 200, black);
          % texture = textureTargetIndex(imageIndex);
          % Screen('DrawTexture', window, textureImage, [], dstRect);
          % Screen('DrawTexture', window, targetTexture_scaling, [], dstRect);
      end

      [~, feedback_onset] = Screen('Flip', window);
      pauseScreen = '\nYou paused the experiment, please try not to wait here much!\nIf you think there is a problem, please contact with the experimenters.\n\n Nurullah Ertaş | Phone Number: +90 542 388 02 37\n\nIf not, the experiment will continue when you press the space';

      while (GetSecs - feedback_onset) < 1
          [keyIsDown, ~, keyCode] = KbCheck(-1);

          if keyCode(pauseKey)
              % Pause routine
              DrawFormattedText(window, pauseScreen, 'center', 'center', [255 255 255]);
              Screen('Flip', window);
              WaitSecs(0.3);
              KbStrokeWait;

          elseif keyCode(ESC)
              % Ask for confirmation
              confirmText = 'Are you sure you want to quit? (Y/N)';
              DrawFormattedText(window, confirmText, 'center', 'center', [255 255 255]);
              Screen('Flip', window);

              KbReleaseWait;  % Wait for key release first (prevents accidental confirm)

              while true
                  [~, ~, keyCodeConfirm] = KbCheck(-1);
                  if keyCodeConfirm(KbName('y'))
                      commandwindow;
                      WaitSecs(1);
                      sca;
                      return
                  elseif keyCodeConfirm(KbName('n'))
                      break  % Just go back to the main loop
                  end
              end
          end
      end

      Screen('FillRect', window, grey);
      [~,feedback_onset] = Screen('Flip', window);
      WaitSecs('UntilTime', feedback_onset + feedbackDuration- 0.5*ifi);
 
        scalingTestOutput = {};
        scalingTestOutput.imageID = imageID;
        scalingTestOutput.response = scaling_index;
        scalingTestOutput.targetScale= targetIndex;
        scalingTestOutput.accuracy = accuracy;
        scalingTestOutput.deviationRate= deviationRate;

        function [angle, radius] = GetPolarCoordinates(h,v,centerH,centerV)
            % get polar coordinates
            hdist   = h-centerH;
            vdist   = v-centerV;
            radius    = sqrt(hdist.*hdist + vdist.*vdist)+eps;
    
            % determine angle using cosine (hyp will never be zero)
            angle = acos(hdist./radius)./pi*180;
    
            % correct angle depending on quadrant
            angle(hdist == 0 & vdist > 0) = 90;
            angle(hdist == 0 & vdist < 0) = 270;
            angle(vdist == 0 & hdist > 0) = 0;
            angle(vdist == 0 & hdist < 0) = 180;
            angle(hdist < 0 & vdist < 0)=360-angle(hdist < 0 & vdist < 0);
            angle(hdist > 0 & vdist < 0)=360-angle(hdist > 0 & vdist < 0);
    
    
        end
    
    % ----------------------------------------------------------
        function [x, y] = polar2xy(angle,radius,centerH,centerV)
            x = round(centerH + radius.*cosd(angle));
            y = round(centerV + radius.*sind(angle));
        end


        function drawCropBox(window, xCenter, yCenter, baseSize, scaleFactor, maskColor)
            % drawCropBox - Draws a square with a central 256x256 hole (crop effect)
            %
            % Parameters:
            %   window      - Psychtoolbox window pointer
            %   xCenter     - X center coordinate of the screen
            %   yCenter     - Y center coordinate of the screen
            %   scaleFactor - Scaling factor for the outer square (e.g., 1.8)
            %   maskColor   - RGB color of the filled mask (e.g., [100 100 100])
    

    
            outerSize = baseSize * scaleFactor;
            innerSize = baseSize;
    
            % Define rectangles
            outerRect = CenterRectOnPoint([0 0 outerSize outerSize], xCenter, yCenter);
            innerRect = CenterRectOnPoint([0 0 innerSize innerSize], xCenter, yCenter);
    
            % Extract coordinates
            left   = outerRect(1);
            top    = outerRect(2);
            right  = outerRect(3);
            bottom = outerRect(4);
    
            innerLeft   = innerRect(1);
            innerTop    = innerRect(2);
            innerRight  = innerRect(3);
            innerBottom = innerRect(4);
    
            % Draw filled regions around the hole
            Screen('FillRect', window, maskColor, [left,        top,        innerLeft,   bottom]);     % Left
            Screen('FillRect', window, maskColor, [innerRight,  top,        right,       bottom]);     % Right
            Screen('FillRect', window, maskColor, [innerLeft,   top,        innerRight,  innerTop]);   % Top
            Screen('FillRect', window, maskColor, [innerLeft,   innerBottom,innerRight,  bottom]);     % Bottom
    
            % Optional: draw a white border around the transparent area
            Screen('FrameRect', window, [1 1 1], innerRect, 2);  % 2 px white border
        end

end
 %}






