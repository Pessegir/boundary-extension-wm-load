% VVIQ
window = screenData.window;

% Talimatlar (her 4 soru öncesi)
instructions = {
    'For items from 1 to 4, think of some relative or friend whom you frequently see (but who is not with you at present), and consider carefully the picture that comes before your mind''s eye.'
    'For items from 5 to 8, visualize a rising sun. Consider carefully the picture that comes before your mind''s eye.'
    'For items from 9 to 12, think of the front of a shop which you often go to. Consider the picture that comes before your mind''s eye.'
    'For items from 13 to 16, think of a country scene which involves trees, mountains, and a lake. Consider the picture that comes before your mind''s eye.'
    };
 
% Sorular
questions = {
    '1. The exact contour of face, head, shoulders, and body.'
    '2. Characteristic poses of head, attitudes of body, etc.'
    '3. The precise carriage, length of step, etc. in walking.'
    '4. The different colors worn in some familiar clothes.'
    '5. The sun is rising above the horizon into a hazy sky.'
    '6. The sky clears and surrounds the sun with blueness.'
    '7. Clouds. A storm blows up, with flashes of lightning.'
    '8. A rainbow appears.'
    '9. The overall appearance of the shop from across the road.'
    '10. A window display including colors, shapes, and details.'
    '11. The color, shape, and details of the door.'
    '12. The counter assistant serves you. Money changes hands.'
    '13. The contours of the landscape.'
    '14. The color and shape of the trees.'
    '15. The color and shape of the lake.'
    '16. A strong wind causes the trees and lake to move.'
    };

% 1–5 arası derecelerin açıklamaları
scale_text = {
    ' No image at all, only "know" you''re thinking of it'
    ' Vague and dim'
    ' Moderately clear and vivid'
    ' Clear and reasonably vivid'
    ' Perfectly clear and vivid as normal vision'
    };

responses = NaN(1, length(questions)); % Yanıtları sakla
rt_all = NaN(1, length(questions));



DrawFormattedText(window, ['\nVividness Of Visual Imagery Questionnaire...' ...
    '\nPlease press the spacebar to start.'], 'center', screenData.yPos, [0, 0, 0]);  % Siyah renk

Screen('Flip', window);

SPACE = KbName('Space');
WaitSecs(2);
[~, keyCode] = KbWait();
while keyCode(SPACE) == 0
    [~, keyCode] = KbWait();
end


% Deney akışı (her 4'lük blok için)
for block = 1:4
    % DrawFormattedText(window, instructions{block}, 'center', 'center', [0 0 0], 70);
    DrawFormattedText(window, [instructions{block} ...
        '\n\nPlease press the spacebar to continue.'], 'center', 'center', [0, 0, 0], 70);
    Screen('Flip', window);
    KbStrokeWait; % Katılımcı tuşa basana kadar bekle

    % O bloğa ait 4 soruyu sırayla göster
    for q = 1:4
        qIndex = (block-1)*4 + q;
        % Screen('FillRect', window, [255 255 255]);
        DrawFormattedText(window, questions{qIndex}, 'center', 150, [0 0 0]);

        % Seçenekleri yaz
        yOffset = 350;
        xOffset = xCenter+20;
        for s = 1:5
            line = [num2str(s) ' =' scale_text{s}];
            DrawFormattedText(window, line, xOffset, yOffset, [0 0 0]);
            yOffset = yOffset + 50;
        end

        Screen('Flip', window);

        rtStart = GetSecs;
        validKeys = [KbName('1!'), KbName('2@'), KbName('3#'), KbName('4$'), KbName('5%')];

        while true
            [keyIsDown, secs, keyCode] = KbCheck;

            if keyIsDown
                pressedKey = find(keyCode);
                if any(ismember(pressedKey, validKeys))
                    response = find(validKeys == pressedKey(1));
                    rt = secs - rtStart;
                    rt_all(qIndex) = rt;
                    responses(qIndex) = response; 
                    KbReleaseWait;
                    break;
                end
            end
        end
        Screen('FillRect', window, grey);
        Screen('Flip', window);
        WaitSecs(0.2);
    end
end

    DrawFormattedText(window, 'Thank you! The questionnaire is complete.\n\nPlease move to the last part of the experiment.\n\nPress Space to continue.', 'center', 'center', [0 0 0]);
    Screen('Flip', window);
    WaitSecs(1);
    % Yanıtları kaydet
    VVIQ_data = [responses', rt_all'];
    save(['sbj' num2str(SbjNo) '_VVIQ_data.mat'], "VVIQ_data");

    WaitSecs(2);
    [~, keyCode] = KbWait();
    while keyCode(SPACE) == 0
        [~, keyCode] = KbWait();
    end
