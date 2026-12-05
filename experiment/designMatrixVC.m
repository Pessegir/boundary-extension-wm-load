function designMatrix_VC = designMatrixVC(numImages, imageRep, conditions)
    
    totalRow = numImages*imageRep;
    designMatrix_VC = zeros(totalRow, 5);
    scaleDegreeOnset = 0.2;
    scaleDegreeOffset = 1.8;

    %TrialNum

    %image ID
    designMatrix_VC(:,1) = 1:totalRow;
   

    for i = 1:imageRep
        onset = i*numImages-(numImages-1);
        offset = numImages*i;
        ids = 1:numImages;
        %designMatrix_VC(onset:offset, 2) = ids(randperm(numImages));
        designMatrix_VC(onset:offset, 2) = ids;
        
        % load Condition
        if i == 1
            conditions_shuffled = repmat(conditions, 1, numImages/length(conditions));
            conditions_shuffled = conditions_shuffled(randperm(length(conditions_shuffled)));
        end
        designMatrix_VC(onset:offset, 3) = conditions_shuffled;
        randOrder = randperm(numImages); 
        designMatrix_VC(onset:offset, :) = designMatrix_VC(onset - 1 + randOrder, :);
    end

    % scale crop beginning factor
    scaleOnsetDegree= scaleDegreeOnset + (scaleDegreeOffset * rand(totalRow,1));
    designMatrix_VC(:, 4) = scaleOnsetDegree;
    
    % Change (1) or no change (0)
    change_shuffled = repmat([1 0], 1,numImages*imageRep/2);
    change_shuffled = change_shuffled(randperm(length(change_shuffled)));
    designMatrix_VC(:, 5) = change_shuffled;
    designMatrix_VC(:,1) = 1:totalRow;



    %load Condition
    %designMatrix_VC(:,2) = repmat([0 2 4], 1,4)

end





